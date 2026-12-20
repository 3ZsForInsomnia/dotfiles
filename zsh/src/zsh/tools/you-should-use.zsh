# Suggests an alias or variable after a command that spelled out what one
# already holds: "Use plat instead of j plat". Covers regular aliases, global
# aliases, and uppercase variables holding a directory. Messages are collected
# in preexec and printed in precmd, so they land after the command's output.
#
# Helpers return through REPLY/reply instead of printing, because capturing
# output with $(...) forks a subshell on every command.

# Variables never worth suggesting, as zsh patterns.
YSU_IGNORED_VARIABLES=(PWD OLDPWD HOME 'POWERLEVEL9K_*' '_P9K_*')

typeset -g _ysu_message=""
# Directory variables, name -> value. Scanning every parameter takes over a
# millisecond, so this is built only when a command has a path in it, and kept
# until the directory changes: `lazyLoad directory` sources files that define
# variables (the W_* ones in commands/devenv/locations.zsh) on cd.
typeset -gA _ysu_directory_variables
typeset -g _ysu_has_variable_snapshot=false

function _ysu_add_message() {
  local suggestion=$1 instead_of=$2

  _ysu_message+="%F{yellow}Use %B${suggestion//\%/%%}%b instead of ${instead_of//\%/%%}%f"$'\n'
}

function _ysu_print_message() {
  [[ -n $_ysu_message ]] || return

  # PROMPT_SUBST would expand the $VARIABLE in a suggestion.
  setopt local_options no_prompt_subst
  print -rnP -- $_ysu_message
  _ysu_message=""
}

function _ysu_starts_with_words() {
  local text=$1 prefix=$2

  [[ $text == "$prefix" || $text == "$prefix "* ]]
}

# Sets REPLY to a word's full alias expansion, following chains like
# plat -> j plat -> jump plat; empty when the word isn't an alias.
function _ysu_expand_alias_word() {
  local word=$1 expansion=$1
  local -A seen

  while [[ -n ${aliases[$word]} && -z ${seen[$word]} ]]; do
    seen[$word]=1
    expansion="${aliases[$word]}${expansion#"$word"}"
    word=${expansion%% *}
  done

  [[ $expansion == "$1" ]] && REPLY="" || REPLY=$expansion
}

# An alias matches when the typed command starts with its value, or the
# expanded one does and the value reaches past the alias that was typed (so
# typing `plat`, expanded to `jump plat`, doesn't suggest `j` for `jump`).
function _ysu_alias_matches() {
  local typed=$1 expanded=$2 typed_alias_length=$3 value=$4
  local reaches_past_typed_alias=$(( ${#value} > typed_alias_length ))

  _ysu_starts_with_words "$typed" "$value" && return 0
  (( reaches_past_typed_alias )) && _ysu_starts_with_words "$expanded" "$value"
}

# Longest value wins; on a tie, the shorter name, then the alphabetically first.
function _ysu_is_better_alias() {
  local name=$1 value=$2 best=$3 best_value=$4

  (( ${#value} != ${#best_value} )) && return $(( ${#value} < ${#best_value} ))
  (( ${#name} != ${#best} )) && return $(( ${#name} > ${#best} ))
  [[ -z $best || $name < $best ]]
}

# Sets reply to the aliases whose value starts with the typed or expanded
# command's first word: the only ones that can match. Narrowing with a pattern
# subscript first keeps the per-alias checks off the other few hundred.
function _ysu_candidate_aliases() {
  local typed_first=${(b)${1%% *}} expanded_first=${(b)${2%% *}}

  reply=(${(k)aliases[(R)(${typed_first}|${expanded_first})(| *)]})
}

function _ysu_check_command_alias() {
  local typed=$1 expanded=$2 name value best="" best_value=""

  _ysu_expand_alias_word "${typed%% *}"
  local typed_alias_length=${#REPLY}

  _ysu_candidate_aliases "$typed" "$expanded"
  for name in $reply; do
    value=${aliases[$name]}
    (( ${#name} < ${#value} )) || continue
    _ysu_alias_matches "$typed" "$expanded" $typed_alias_length "$value" || continue
    _ysu_is_better_alias "$name" "$value" "$best" "$best_value" && best=$name best_value=$value
  done

  [[ -n $best ]] && _ysu_add_message "$best" "$best_value"
}

# Suggests every global alias whose value the typed command spells out, longest
# first, skipping values inside one already suggested (`| sort` within USD's
# `| sort | uniq -c | sort -nr`).
function _ysu_check_global_aliases() {
  local typed=" $1 " name value entry
  local -a by_value_length suggested_values

  for name value in "${(@kv)galiases}"; do
    (( ${#name} < ${#value} )) && by_value_length+=("${#value} $name")
  done

  for entry in ${(On)by_value_length}; do
    name=${entry#* } value=${galiases[${entry#* }]}
    [[ $typed == *" $value "* ]] || continue
    (( ${suggested_values[(I)*${(b)value}*]} )) && continue
    suggested_values+=($value)
    _ysu_add_message $name $value
  done
}

function _ysu_unignored_uppercase_variables() {
  local pattern
  reply=(${(M)${(k)parameters}:#[A-Z]*})

  for pattern in $YSU_IGNORED_VARIABLES; do
    reply=(${reply:#${~pattern}})
  done
}

function _ysu_snapshot_variables() {
  local name value
  _ysu_directory_variables=()

  _ysu_unignored_uppercase_variables
  for name in $reply; do
    [[ ${parameters[$name]} == scalar* ]] || continue
    value=${${(P)name}%/}
    [[ $value == /?* && -d $value ]] && _ysu_directory_variables[$name]=$value
  done

  _ysu_has_variable_snapshot=true
}

function _ysu_expire_variable_snapshot() {
  _ysu_has_variable_snapshot=false
}

# Sets REPLY to the path rewritten with the variable holding its longest
# leading part, on whole segments; empty when no variable does.
function _ysu_variable_for_path() {
  local path_word=$1 name value best="" best_value=""

  [[ $path_word == "~" || $path_word == "~/"* ]] && path_word="$HOME${path_word#\~}"

  for name value in "${(@kv)_ysu_directory_variables}"; do
    (( ${#value} > ${#best_value} )) || continue
    [[ $path_word == "$value" || $path_word == "$value/"* ]] && best=$name best_value=$value
  done

  [[ -n $best ]] && REPLY="\$$best${path_word#"$best_value"}" || REPLY=""
}

function _ysu_check_variables() {
  local word

  for word in ${(z)1}; do
    word=${(Q)word}
    [[ $word == /* || $word == "~"* ]] || continue
    [[ $_ysu_has_variable_snapshot == true ]] || _ysu_snapshot_variables
    _ysu_variable_for_path $word
    [[ -n $REPLY ]] && _ysu_add_message $REPLY $word
  done
}

# preexec gets the command as typed ($1) and with every alias expanded ($2).
function _ysu_check_command() {
  local typed=$1 expanded=$2

  _ysu_check_command_alias "$typed" "$expanded"
  _ysu_check_global_aliases "$typed"
  _ysu_check_variables "$typed"
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _ysu_check_command
add-zsh-hook precmd _ysu_print_message
add-zsh-hook chpwd _ysu_expire_variable_snapshot
