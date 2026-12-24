# Loads variables from the nearest .env and .env.local on every directory
# change: walking up from the current folder to the repo root (the folder with
# .git, or $HOME outside a repo), the first folder with either file wins, and
# .env.local overrides .env. Leaving that folder unsets what was loaded and
# restores anything it overwrote.
#
# Values are parsed, never sourced: only KEY=value lines (optionally prefixed
# with `export `, values optionally quoted) are read, so a .env can't run code.

zmodload zsh/mapfile

typeset -g _dotenv_loaded_folder=""
typeset -ga _dotenv_loaded_names
# Values the loaded names had before loading, for the ones that were set.
typeset -gA _dotenv_previous_values

# Sets REPLY to the nearest folder with a .env or .env.local, or empty.
function _dotenv_folder() {
  local folder=$PWD

  while true; do
    if [[ -f $folder/.env || -f $folder/.env.local ]]; then
      REPLY=$folder
      return
    fi
    [[ -e $folder/.git || $folder == $HOME || $folder == / ]] && break
    folder=${folder:h}
  done

  REPLY=""
}

# Sets REPLY to a value without its quotes (up to the closing quote, ignoring
# anything after it) or, when unquoted, without a trailing ` # comment` or
# trailing spaces.
function _dotenv_unquote() {
  setopt local_options extended_glob
  local value=$1 quote=${1[1]}

  if [[ $quote == [\"\'] ]]; then
    REPLY=${${value[2,-1]}%%$quote*}
  else
    REPLY=${${value%%[[:space:]]#\#*}%%[[:space:]]#}
  fi
}

# Sets reply to name/value pairs from one file.
function _dotenv_parse() {
  setopt local_options extended_glob
  local line name

  reply=()
  for line in "${(@f)mapfile[$1]}"; do
    line=${${line##[[:space:]]#}#export }
    [[ $line == [A-Za-z_][A-Za-z0-9_]#=* ]] || continue
    name=${line%%=*}
    _dotenv_unquote "${line#*=}"
    reply+=("$name" "$REPLY")
  done
}

function _dotenv_remember() {
  local name=$1

  (( ${_dotenv_loaded_names[(Ie)$name]} )) && return
  _dotenv_loaded_names+=("$name")
  (( ${+parameters[$name]} )) && _dotenv_previous_values[$name]=${(P)name}
}

function _dotenv_load() {
  local folder=$1 file name value

  for file in $folder/.env $folder/.env.local; do
    [[ -f $file ]] || continue
    _dotenv_parse $file
    for name value in "${reply[@]}"; do
      _dotenv_remember $name
      export "$name=$value"
    done
  done

  _dotenv_loaded_folder=$folder
}

function _dotenv_unload() {
  local name

  for name in $_dotenv_loaded_names; do
    if (( ${+_dotenv_previous_values[$name]} )); then
      export "$name=${_dotenv_previous_values[$name]}"
    else
      unset "$name"
    fi
  done

  _dotenv_loaded_folder="" _dotenv_loaded_names=() _dotenv_previous_values=()
}

function _dotenv_on_directory_change() {
  _dotenv_folder
  local folder=$REPLY

  [[ $folder == $_dotenv_loaded_folder ]] && return
  [[ -n $_dotenv_loaded_folder ]] && _dotenv_unload
  [[ -n $folder ]] && _dotenv_load $folder
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _dotenv_on_directory_change
_dotenv_on_directory_change
