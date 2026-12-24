# Caches a command's output in a plain file for a while. Works in a bare
# `zsh -c` (fzf previews run that way), so it uses nothing from the
# interactive shell.

zmodload -F zsh/stat b:zstat
zmodload -F zsh/files b:zf_mkdir b:zf_mv b:zf_rm
zmodload zsh/datetime zsh/mapfile

typeset -g ZSH_COMMAND_CACHE_DIR=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/command-output

# Sets REPLY to the file for a key. Keys can contain anything but `/`, which
# is swapped for `%`.
function _cache_file_for() {
  REPLY=$ZSH_COMMAND_CACHE_DIR/${1//\//%}
}

function _cache_is_fresh() {
  local file=$1 ttl=$2
  local -a modified

  [[ -f $file ]] && zstat -A modified +mtime -- $file 2>/dev/null || return 1
  (( EPOCHSECONDS - modified[1] < ttl ))
}

# Prints a command's output, from the cache while it's younger than the TTL,
# otherwise by running the command and caching what it prints. A command that
# fails isn't cached, and its exit status is returned.
#
# $1: Key, e.g. kube:prod-cluster:pods:default
# $2: TTL in seconds
# $@: The command, after the first two
function cache_get() {
  local key=$1 ttl=$2 output
  shift 2
  _cache_file_for $key
  local file=$REPLY

  if _cache_is_fresh $file $ttl; then
    output=${mapfile[$file]}
  else
    output=$("$@") || return
    zf_mkdir -p ${file:h}
    print -rn -- $output > $file.$$ && zf_mv -f $file.$$ $file
  fi

  [[ -n $output ]] && print -r -- $output
}

# Deletes cached entries whose key matches a pattern.
#
# $1: Key pattern, e.g. 'kube:prod-cluster:*'
function cache_invalidate() {
  _cache_file_for $1
  local -a files=(${~REPLY}(N))

  (( ${#files} )) && zf_rm -f -- $files
}
