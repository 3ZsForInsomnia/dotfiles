# Make a directory, including parents, and cd into it.
#
# $1: Directory
function mkcd() {
  if [ -z "$1" ]; then
    echo "Usage: mkcd <directory>"
    return 1
  fi

  mkdir -p "$1" && cd "$1" || return 1
}

# Open a file, folder, or URL with the system's default app.
# A bare www. address gets https:// added.
#
# $1: File, folder, or URL
function o() {
  if [[ $1 == "www."* ]]; then
    str="https://$1"
  else
    str=$1
  fi

  open_command=""
  if [[ "$MY_SYSTEM" == "mac" ]]; then
    open_command="command open"
  elif [[ "$MY_SYSTEM" == "linux" ]]; then
    open_command="xdg-open"
  fi

  command="$open_command $str"
  eval "$command"
}

# Copy a file to <file>.bak next to it.
#
# $1: File
function backup() {
  eval 'cp $1 $1.bak'
}

# Extract an archive, picking the tool by its extension (tar, zip, gz,
# bz2, rar, 7z, Z).
#
# $1: Archive file
function extract() {
  if [ -f "$1" ]; then
    case "$1" in
    *.tar.bz2) tar xjf "$1" ;;
    *.tar.gz) tar xzf "$1" ;;
    *.bz2) bunzip2 "$1" ;;
    *.rar) unrar e "$1" ;;
    *.gz) gunzip "$1" ;;
    *.tar) tar xf "$1" ;;
    *.tbz2) tar xjf "$1" ;;
    *.tgz) tar xzf "$1" ;;
    *.zip) unzip "$1" ;;
    *.Z) uncompress "$1" ;;
    *.7z) 7z x "$1" ;;
    *) echo "'$1' cannot be extracted" ;;
    esac
  else
    echo "'$1' is not a valid file"
  fi
}

# Make a file executable. Takes the file.
alias makeExecutable='chmod +x'

# Count lines in the files under the current folder.
# Suggests tokei, which does this better.
#
# $1: [Optional] File extension to limit to, e.g. ts
function lineCountForFolder() {
  echo "Consider using 'tokei' instead (it should already be installed)"

  local cmd=""
  if command -v fd &>/dev/null; then
    cmd="fd"
  elif command -v find &>/dev/null; then
    cmd="find"
  else
    echo "Neither fd nor find command available"
    return 1
  fi

  if [ -z "$1" ]; then
    if [[ "$cmd" == "fd" ]]; then
      fd --glob '*.*' | xargs wc -l
    else
      find . -type f | xargs wc -l
    fi
  else
    if [[ "$cmd" == "fd" ]]; then
      fd --glob "*.${1}" | xargs wc -l
    else
      find . -type f -name "*.${1}" | xargs wc -l
    fi
  fi
}

# Count lines. Takes files, or counts stdin.
alias lc='wc -l'
