# In a repo, loads variables from the nearest .env and .env.local on every
# directory change, walking up from the current folder to the repo root (the
# folder with .git). .env.local overrides .env. Only KEY=value lines are read.

zmodload zsh/mapfile

# Sets REPLY to the nearest folder in the repo with a .env or .env.local, or
# empty when there's none or the current folder isn't in a repo.
function _dotenv_folder() {
  local folder=$PWD

  REPLY=""
  while [[ $folder != / ]]; do
    [[ -z $REPLY && ( -f $folder/.env || -f $folder/.env.local ) ]] && REPLY=$folder
    [[ -e $folder/.git ]] && return
    folder=${folder:h}
  done

  REPLY=""
}

function _dotenv_load_file() {
  setopt local_options extended_glob
  local line value

  for line in "${(@f)mapfile[$1]}"; do
    line=${${line##[[:space:]]#}#export }
    [[ $line == [A-Za-z_][A-Za-z0-9_]#=* ]] || continue
    value=${line#*=}
    [[ $value == \"*\" || $value == \'*\' ]] && value=${value[2,-2]}
    export "${line%%=*}=$value"
  done
}

function _dotenv_on_directory_change() {
  _dotenv_folder
  [[ -n $REPLY ]] || return

  [[ -f $REPLY/.env ]] && _dotenv_load_file $REPLY/.env
  [[ -f $REPLY/.env.local ]] && _dotenv_load_file $REPLY/.env.local
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _dotenv_on_directory_change
_dotenv_on_directory_change
