# use_op_item: load every field of a 1Password item into the environment
#
#   use_op_item op://app/db        one variable per field, named after its label, uppercased
#   use_op_item DB=op://app/db     the same, with DB_ as a prefix
#
# Fields without a label or a value are skipped. When two fields share a label, the later one wins.
# All items in one call are read in parallel, and the call loads everything or nothing.

# $1: variable name prefix (optional)
# stdin: op item get JSON
# stdout: NUL-delimited name/value pairs
_op_item_emit() {
  jq -j --arg prefix "$1" '
    def envname: ascii_upcase | gsub("[^A-Z0-9_]"; "_");
    (if $prefix != "" then $prefix + "_" else "" end) as $p
    | (.fields // [])[]
    | select((.label // "") != "" and (.value | type) == "string" and .value != "")
    | ($p + (.label | envname)), "\u0000", .value, "\u0000"'
}

# $1: vault, $2: item
# stdout: op's exit status and the item JSON, each followed by NUL. op runs to completion before
# anything is written, so a reader that is busy with an earlier item does not hold this one up.
_op_item_fetch() {
  local json rc=0
  json=$(op item get "$2" --format json --reveal --vault "$1") || rc=$?
  printf '%s\0%s\0' "$rc" "$json"
}

# $1...: vault and item pairs
# stdout: _op_item_fetch output for each pair, in order. All reads run at once, as process
# substitutions that cat reads one after another.
_op_item_fetch_all() {
  local cmd=cat
  while [[ $# -gt 0 ]]; do
    cmd+=" <(_op_item_fetch $(printf '%q %q' "$1" "$2"))"
    shift 2
  done
  eval "$cmd"
}

use_op_item() {
  if [[ $# -eq 0 ]]; then
    log_error "use_op_item: usage: use_op_item [PREFIX=]op://vault/item ..."
    return 1
  fi
  has op || { log_error "use_op_item: op not found"; return 1; }
  has jq || { log_error "use_op_item: jq not found"; return 1; }

  local arg prefix ref path key value rc i failed=""
  local -a prefixes=() refs=() vaults=() items=() jsons=() keys=() values=()
  for arg in "$@"; do
    prefix="" ref=$arg
    if [[ $arg != op://* && $arg == *=* ]]; then
      prefix=${arg%%=*}
      ref=${arg#*=}
    fi
    path=${ref#op://}
    if [[ $ref != op://* || $path != ?*/?* || ${path#*/} == */* ]]; then
      log_error "use_op_item: invalid item reference '$ref', expected op://vault/item"
      return 1
    fi
    prefixes+=("$prefix")
    refs+=("$ref")
    vaults+=("${path%%/*}")
    items+=("${path#*/}")
  done

  local -a pairs=()
  for i in "${!items[@]}"; do
    pairs+=("${vaults[$i]}" "${items[$i]}")
  done
  i=0
  while IFS= read -r -d '' rc && IFS= read -r -d '' value; do
    [[ $rc == 0 ]] || failed=${failed:-${refs[$i]}}
    jsons[i]=$value
    i=$((i + 1))
  done < <(_op_item_fetch_all "${pairs[@]}")
  [[ $i -eq ${#items[@]} ]] || failed=${failed:-${refs[$i]}}

  if [[ -n $failed ]]; then
    log_error "use_op_item: failed to read $failed"
    return 1
  fi

  for i in "${!items[@]}"; do
    while IFS= read -r -d '' key && IFS= read -r -d '' value; do
      if [[ ! $key =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
        log_error "use_op_item: invalid variable name '$key'"
        return 1
      fi
      keys+=("$key")
      values+=("$value")
    done < <(printf '%s' "${jsons[$i]}" | _op_item_emit "${prefixes[$i]}")
  done

  for i in ${keys[@]+"${!keys[@]}"}; do
    export "${keys[$i]}=${values[$i]}"
  done

  log_status "use_op_item: loaded ${#keys[@]} variable(s)"
}
