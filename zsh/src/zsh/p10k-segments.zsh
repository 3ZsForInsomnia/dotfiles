# Custom Powerlevel10k segments. p10k calls prompt_<name> for each <name> in its
# prompt element lists in .p10k.zsh. These deliberately have no instant_prompt_*
# version: they change with the directory and environment, which instant prompt
# can't replay, so they appear once the full prompt has loaded.

# Venv names that say nothing on their own, so the project directory is shown instead
_PROJECT_VENV_GENERIC_NAMES=(venv .venv env virtualenv)
typeset -gA _project_venv_versions

# Sets REPLY to the Python version recorded in a venv's pyvenv.cfg, or to empty.
function _project_venv_read_version() {
  REPLY=""
  [[ -r $1 ]] || return

  local line
  for line in "${(@f)$(<$1)}"; do
    if [[ $line == (version|version_info)\ =\ * ]]; then
      REPLY=${line#*= }
      return
    fi
  done
}

# The active venv's name and Python version, hidden for the global venv that's
# always active (~/.global-py), so it only shows for a project's own venv.
function prompt_project_venv() {
  [[ -z $VIRTUAL_ENV || $VIRTUAL_ENV == $HOME/.global-py ]] && return

  if (( ! ${+_project_venv_versions[$VIRTUAL_ENV]} )); then
    _project_venv_read_version "$VIRTUAL_ENV/pyvenv.cfg"
    _project_venv_versions[$VIRTUAL_ENV]=$REPLY
  fi

  local name=${VIRTUAL_ENV:t}
  (( ${_PROJECT_VENV_GENERIC_NAMES[(Ie)$name]} )) && name=${VIRTUAL_ENV:h:t}

  local text="${name//\%/%%} ${_project_venv_versions[$VIRTUAL_ENV]}"
  p10k segment -b 4 -f 0 -i PYTHON_ICON -r -t "${text% }"
}
