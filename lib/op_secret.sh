# use_op_secret: load 1Password secrets into the environment
#
#   use_op_secret op://app/db/password           exports PASSWORD, named after the field
#   use_op_secret op://app/cloud/API_TOKEN       exports API_TOKEN
#   use_op_secret DB_PASS=op://app/db/password   the same secret with an explicit variable name
#
# References use the 1Password secret reference syntax, query parameters included, for example
# ?attribute=otp. Authentication is whatever the op CLI uses: the desktop app integration, or a
# service account through OP_SERVICE_ACCOUNT_TOKEN.
#
# All references in one call are read with a single `op run`, so passing them together is faster
# than calling use_op_secret once per reference. The call loads everything or nothing.

# $1: secret reference, op://vault/item[/section]/field[?query]
# stdout: variable name, the last path segment uppercased, as in direnv-aws
_op_secret_name() {
  local path=${1#op://}
  path=${path%%\?*}
  printf '%s' "${path##*/}" | tr '[:lower:]' '[:upper:]' | tr -c 'A-Z0-9_' '_'
}

# $@: secret references
# stdout: the secret values, in order, each followed by NUL. Nothing when a read fails.
_op_secret_read() {
  (
    local var i=0 ref
    # op run resolves every op:// variable in its environment. Drop the ones that are not ours,
    # so an unrelated reference cannot fail the read, and pass ours under private names, so a
    # secret named PATH or HOME cannot break op itself.
    while IFS= read -r var; do
      [[ ${!var-} == op://* ]] && unset "$var"
    done < <(compgen -e)
    local -a keys=()
    for ref in "$@"; do
      export "__DIRENV_OP_SECRET_$i=$ref"
      keys+=("__DIRENV_OP_SECRET_$i")
      i=$((i + 1))
    done
    # shellcheck disable=SC2016
    op run --no-masking -- "${BASH:-bash}" -c 'for n; do printf "%s\0" "${!n}"; done' _ "${keys[@]}"
  )
}

use_op_secret() {
  if [[ $# -eq 0 ]]; then
    log_error "use_op_secret: usage: use_op_secret [NAME=]op://vault/item/field ..."
    return 1
  fi
  has op || { log_error "use_op_secret: op not found"; return 1; }

  local arg name ref seen value i
  local -a names=() refs=() values=()
  for arg in "$@"; do
    name="" ref=$arg
    # a reference can contain = in its query, so only split a name off when it is not a reference
    if [[ $arg != op://* && $arg == *=* ]]; then
      name=${arg%%=*}
      ref=${arg#*=}
    fi
    if [[ $ref != op://*/*/* ]]; then
      log_error "use_op_secret: invalid secret reference '$ref', expected op://vault/item/field"
      return 1
    fi
    [[ -n $name ]] || name=$(_op_secret_name "$ref")
    if [[ ! $name =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
      log_error "use_op_secret: invalid variable name '$name'"
      return 1
    fi
    for seen in ${names[@]+"${names[@]}"}; do
      if [[ $seen == "$name" ]]; then
        log_error "use_op_secret: more than one reference is named $name, use NAME= to tell them apart"
        return 1
      fi
    done
    names+=("$name")
    refs+=("$ref")
  done

  while IFS= read -r -d '' value; do
    values+=("$value")
  done < <(_op_secret_read "${refs[@]}")

  if [[ ${#values[@]} -ne ${#refs[@]} ]]; then
    if [[ ${#refs[@]} -eq 1 ]]; then
      log_error "use_op_secret: failed to read ${refs[0]}"
    else
      log_error "use_op_secret: failed to read ${#refs[@]} secrets, see the op error above"
    fi
    return 1
  fi

  for i in "${!names[@]}"; do
    value=${values[$i]}
    # a trailing newline is not part of the value, as with op read
    while [[ $value == *$'\n' ]]; do value=${value%$'\n'}; done
    export "${names[$i]}=$value"
  done

  log_status "use_op_secret: loaded ${#names[@]} variable(s)"
}
