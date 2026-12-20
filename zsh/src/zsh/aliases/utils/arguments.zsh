# Print the first argument, or the second when the first is empty.
#
# $1: Value
# $2: Default
function default() {
  if [[ -z "$1" ]]; then
    echo "$2"
  else
    echo "$1"
  fi
}

# Succeed if a value is one of the allowed ones; otherwise print them and fail.
#
# $1: Value to check
# $@: Allowed values, after the first
function checkArgument() {
  local arg_to_check="$1"
  shift
  local allowed_values=("$@")

  local is_allowed=0

  for value in "${allowed_values[@]}"; do
    if [[ "$arg_to_check" == "$value" ]]; then
      is_allowed=1
      break
    fi
  done

  if ((is_allowed)); then
    return 0 # Success
  else
    echo "Error: '$arg_to_check' is not an allowed value."
    echo "Allowed values are: ${allowed_values[@]}"
    return 1 # Failure
  fi
}
