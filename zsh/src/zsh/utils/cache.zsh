# Caches a command's output in a plain file for a while. Works in a bare
# `zsh -c` (fzf previews run that way), so it uses nothing from the
# interactive shell.

zmodload -F zsh/stat b:zstat
zmodload -F zsh/files b:zf_mkdir b:zf_mv b:zf_rm
zmodload zsh/datetime zsh/mapfile zsh/system

typeset -g ZSH_COMMAND_CACHE_DIR=${XDG_CACHE_HOME:-$HOME/.cache}/zsh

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

# Runs a command and stores its output in a cache file, setting REPLY to it.
# A failing command stores nothing and returns its status. The temp file is
# named by the real process id, so background refreshes can't collide.
function _cache_refresh() {
  local file=$1 output
  shift
  output=$("$@") || return

  local temp_file=$file.$sysparams[pid]
  zf_mkdir -p ${file:h}
  print -rn -- $output > $temp_file && zf_mv -f $temp_file $file
  REPLY=$output
}

# Prints a command's output, from the cache while it's younger than the TTL,
# otherwise by running the command and caching what it prints. A command that
# fails isn't cached, and its exit status is returned.
#
# -b: When the cache is older than the TTL, print it anyway and refresh it in
#   the background for next time; only an empty cache waits on the command.
# $1: Key, e.g. kube:prod-cluster:pods:default
# $2: TTL in seconds
# $@: The command, after the first two
function cache_get() {
  local refresh_in_background=false
  [[ $1 == -b ]] && { refresh_in_background=true; shift }
  local key=$1 ttl=$2 output
  shift 2
  _cache_file_for $key
  local file=$REPLY

  if _cache_is_fresh $file $ttl; then
    output=${mapfile[$file]}
  elif $refresh_in_background && [[ -f $file ]]; then
    output=${mapfile[$file]}
    _cache_refresh $file "$@" &>/dev/null &!
  else
    _cache_refresh $file "$@" || return
    output=$REPLY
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
