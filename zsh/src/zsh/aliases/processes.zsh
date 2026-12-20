# Show memory usage: vm_stat in MB on macOS, free on Linux.
function seeMemory() {
  if [[ "$MY_SYSTEM" == "mac" ]]; then
    vm_stat | perl -ne '/page size of (\d+)/ and $size=$1; /Pages\s+([^:]+)[^\d]+(\d+)/ and printf("%-16s % 16.2f MB\n", "$1:", $2 * $size / 1048576);'
  elif [[ "$MY_SYSTEM" == "linux" ]]; then
    free -m
  else
    echo "Memory stats not supported on this platform"
  fi
}

# Watch CPU usage in htop, or top when htop isn't installed.
function seeCpu() {
  if command -v htop &>/dev/null; then
    htop
  elif [[ "$MY_SYSTEM" == "mac" ]]; then
    top -o cpu
  elif [[ "$MY_SYSTEM" == "linux" ]]; then
    top
  else
    echo "CPU monitor not available"
  fi
}

# The five processes with the most open files.
function sortProcsByFilesOpen() {
  if command -v lsof &>/dev/null; then
    lsof -n | awk '{print $1}' | uniq -c | sort -rn | head -n 5
  else
    echo "Error: lsof command not found"
    return 1
  fi
}

# Show what's listening on a TCP port.
#
# $1: Port
function getProcessUsingPort() {
  if [[ -z "$1" ]]; then
    echo "Usage: getProcessUsingPort <port_number>"
    return 1
  fi

  if [[ "$MY_SYSTEM" == "mac" ]]; then
    lsof -iTCP:"$1" -sTCP:LISTEN
  elif [[ "$MY_SYSTEM" == "linux" ]]; then
    lsof -iTCP:"$1" -sTCP:LISTEN
  else
    netstat -ano | grep "LISTENING" | grep ":$1"
  fi
}

# Kill whatever is listening on a TCP port.
#
# $1: Port
function killPort() {
  port="$1"
  pids=$(getProcessUsingPort "$port" | awk 'NR>1 {print $2}' | sort -u | tr '\n' ' ' | xargs)
  if [[ -n "$pids" ]]; then
    echo "Killing processes $pids using TCP port $port"
    kill -9 $pids
  else
    echo "No process found using TCP port $port"
  fi
}

# Kill every process whose command line matches a pattern.
#
# $1: Pattern (as for pgrep -f)
function killProcess() {
  if [ -z "$1" ]; then
    echo "Usage: killProcess <process_name>"
    return 1
  fi
  pids=$(pgrep -f "$1")
  if [ -n "$pids" ]; then
    echo "Killing processes matching: $1"
    kill -9 $pids
  else
    echo "No processes matching: $1"
  fi
}

# Kill every process whose command line matches a pattern. Takes the pattern.
alias kp='killProcess'
