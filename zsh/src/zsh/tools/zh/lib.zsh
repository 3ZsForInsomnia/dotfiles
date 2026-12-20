# zh: find the functions and aliases in this zsh config by tag. Tags come from
# each file's path (commands/git/prune.zsh is tagged git and prune), descriptions
# from the comment block right above each definition; parse.py documents the
# format. Parsed entries are cached as one TSV file per source file, and a file
# is re-parsed only when it's newer than its cache file.
#
# Sourced on the first call of zh or zhf (autoloaded from ./functions).

zmodload zsh/mapfile
zmodload -F zsh/files b:zf_rm

typeset -g ZH_DIR=${${(%):-%x}:A:h}
typeset -g ZH_CACHE_DIR=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zh
# Resolved now, in the interactive shell: fzf runs the preview through a fresh
# `zsh -c`, whose .zshenv puts /usr/bin (macOS's Python 3.9) first on PATH.
typeset -g ZH_PYTHON=${commands[python3]:-python3}
# Folders under $ZSH_CONFIG_DIR that zh lists.
typeset -ga ZH_SOURCE_DIRS=(commands)
# Pushes each row's searchable text past the right edge of fzf's list.
typeset -g ZH_ROW_PADDING=${(l:1000:: :)}
typeset -g ZH_BOLD=$'\e[1m' ZH_DIM=$'\e[2m' ZH_RESET=$'\e[0m'

# TSV field positions, matching ENTRY_FIELDS in parse.py.
typeset -gi ZH_KIND=1 ZH_NAME=2 ZH_TAGS=3 ZH_FILE=4 ZH_LINE=5 ZH_DESCRIPTION=6 ZH_ARGS=7 ZH_FLAGS=8 ZH_EXPANSION=9

function _zh_cache_file_for() {
  REPLY=$ZH_CACHE_DIR/${1#$ZSH_CONFIG_DIR/}.tsv
}

# Sets reply to the files zh lists. index.zsh files only load the others,
# and nothing in a utils folder is meant to be typed.
function _zh_source_files() {
  setopt local_options extended_glob

  reply=($ZSH_CONFIG_DIR/${^ZH_SOURCE_DIRS}/**/*.zsh~*/index.zsh~*/utils/*(N-.))
}

# Sets reply to the given source files that are newer than their cache file.
function _zh_stale_files() {
  local source_file
  local -a stale

  for source_file in "$@"; do
    _zh_cache_file_for $source_file
    [[ -f $REPLY && ! $source_file -nt $REPLY ]] || stale+=($source_file)
  done

  reply=($stale)
}

# Deletes cache files whose source isn't among the given (listed) files:
# moved, deleted, or no longer listed.
function _zh_drop_orphaned_cache_files() {
  local cache_file source_file
  local -A listed

  for source_file in "$@"; do
    listed[$source_file]=1
  done

  for cache_file in $ZH_CACHE_DIR/**/*.tsv(N.); do
    source_file=$ZSH_CONFIG_DIR/${${cache_file#$ZH_CACHE_DIR/}%.tsv}
    (( $+listed[$source_file] )) || zf_rm -- $cache_file
  done
}

function _zh_refresh_cache() {
  _zh_source_files
  local -a source_files=($reply)

  _zh_stale_files $source_files
  if (( ${#reply} )); then
    $ZH_PYTHON $ZH_DIR/parse.py --root $ZSH_CONFIG_DIR --cache $ZH_CACHE_DIR -- $reply || return
  fi

  _zh_drop_orphaned_cache_files $source_files
}

function _zh_fields() {
  reply=("${(@ps:\t:)1}")
}

# Sets REPLY to a pattern matching entries whose tags field (the third) has a
# tag starting with any of the terms, ignoring case. Filtering the whole array
# with one pattern is ~10x faster than checking entries one by one.
function _zh_tagged_pattern() {
  local tab=$'\t'
  local field="[^$tab]#"

  REPLY="$field$tab$field$tab(|$field )(#i)(${(j:|:)${(@b)@}})*"
}

# Sets reply to the cached entries tagged with any of the terms, or all of them
# when there are none, ordered by file and then line.
function _zh_entries_tagged() {
  setopt local_options extended_glob
  local cache_file
  local -a entries

  for cache_file in $ZH_CACHE_DIR/**/*.tsv(N.on); do
    entries+=(${(f)mapfile[$cache_file]})
  done

  if (( ! $# )); then
    reply=($entries)
    return
  fi

  _zh_tagged_pattern "$@"
  reply=(${(M)entries:#${~REPLY}})
}

function _zh_print_entry() {
  local kind=$1 name=$2 description=$3 line

  print -r -- "  ${ZH_DIM}[$kind]${ZH_RESET} ${ZH_BOLD}$name${ZH_RESET}"
  if [[ -n $description ]]; then
    for line in "${(@f)${(g::)description}}"; do
      print -r -- "    $line"
    done
  fi
  print
}

function _zh_print_entries() {
  local entry current_file=""

  for entry in "$@"; do
    _zh_fields $entry
    if [[ $reply[ZH_FILE] != $current_file ]]; then
      current_file=$reply[ZH_FILE]
      print -r -- "${ZH_BOLD}$current_file${ZH_RESET}"
    fi
    _zh_print_entry "$reply[ZH_KIND]" "$reply[ZH_NAME]" "$reply[ZH_DESCRIPTION]"
  done
}

# Sets reply to one fzf row per entry: `[kind] name tags` padded off-screen,
# then tab-separated file, line, and the searchable text: the comment, then an
# alias's expansion, so `git checkout main` finds an alias for it even when it
# has no description.
function _zh_fzf_rows() {
  local entry name visible searchable name_width=0
  local -a fields rows

  for name in ${${@#*$'\t'}%%$'\t'*}; do
    (( ${#name} > name_width )) && name_width=${#name}
  done

  for entry in "$@"; do
    fields=("${(@ps:\t:)entry}")
    visible="${(r:9:)${:-[$fields[ZH_KIND]]}} ${(r:$name_width:)fields[ZH_NAME]}  $fields[ZH_TAGS]"
    searchable=${${:-$fields[ZH_DESCRIPTION] $fields[ZH_ARGS] $fields[ZH_FLAGS] $fields[ZH_EXPANSION]}//\\n/ }
    rows+=("$visible$ZH_ROW_PADDING"$'\t'"$fields[ZH_FILE]"$'\t'"$fields[ZH_LINE]"$'\t'"$searchable")
  done

  reply=($rows)
}

function _zh_report_no_matches() {
  print -u2 -r -- "zh: nothing tagged ${(j:, :)@}"
}

function _zh_list() {
  _zh_refresh_cache || return
  _zh_entries_tagged "$@"
  (( ${#reply} )) || { _zh_report_no_matches "$@"; return 1 }

  _zh_print_entries "${reply[@]}"
}

function _zh_browse() {
  local selected
  local preview="$ZH_PYTHON ${(q)ZH_DIR}/preview.py --root ${(q)ZSH_CONFIG_DIR} --cache ${(q)ZH_CACHE_DIR} {2} {3}"

  _zh_refresh_cache || return
  _zh_entries_tagged "$@"
  (( ${#reply} )) || { _zh_report_no_matches "$@"; return 1 }
  _zh_fzf_rows "${reply[@]}"

  selected=$(print -rl -- "${reply[@]}" | fzf --delimiter=$'\t' --no-hscroll --ellipsis='' \
    --layout=reverse --header='Enter: put the name on the command line' \
    --preview=$preview --preview-window='right,60%,wrap') || return
  print -z -- ${${=selected}[2]}
}

function _zh_rebuild() {
  zf_rm -rf -- $ZH_CACHE_DIR
  _zh_refresh_cache
}

function _zh_usage() {
  print -r -- "Usage: zh [tag...]   list functions and aliases tagged with any of the tags
       zh           browse everything in fzf
       zhf [tag...] browse the tagged ones in fzf
       zh --rebuild re-parse every file

Tags come from file paths: commands/git/prune.zsh is tagged git and prune.
A tag matches by prefix, so kube finds kubernetes."
}

function _zh_main() {
  case $1 in
    -h|--help) _zh_usage ;;
    --rebuild) _zh_rebuild ;;
    "") _zh_browse ;;
    *) _zh_list "$@" ;;
  esac
}
