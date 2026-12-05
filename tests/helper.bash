# Shared setup for the bats tests.
#
# Source it inside a `bash -c` script and call `load_libs`, which defines direnv's stdlib
# (has, log_error, log_status) and then the helpers under test. Tests stub `op` with a shell
# function, so nothing talks to the real service.

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)"

load_libs() {
  local lib
  # direnv prints nothing from log_status/log_error unless a log format is set
  export DIRENV_LOG_FORMAT="%s"
  eval "$(direnv stdlib)"
  for lib in "$LIB_DIR"/*.sh; do
    # shellcheck disable=SC1090
    source "$lib"
  done
}

# Stub for `op run`, used by use_op_secret. Define op_resolve to print the value of a reference
# (or fail), then call op_run_stub from an `op` stub. Like op run, it replaces every op://
# variable in the environment with its value and then runs the command.
op_run_stub() {
  [[ $1 == run ]] || return 1
  while [[ $# -gt 0 && $1 != -- ]]; do shift; done
  shift
  (
    local var value
    for var in $(compgen -e); do
      [[ ${!var} == op://* ]] || continue
      # the x keeps trailing newlines that command substitution would strip
      value=$(op_resolve "${!var}" && printf x) || exit 1
      export "$var=${value%x}"
    done
    "$@"
  )
}
