# On every directory change inside a repo, sources the repo root's .env and
# .env.local, exporting what they set.

function _dotenv_source_repo_root() {
  local folder=$PWD

  while [[ $folder != / && ! -e $folder/.git ]]; do
    folder=${folder:h}
  done
  [[ -e $folder/.git ]] || return

  setopt local_options all_export
  [[ -f $folder/.env ]] && source $folder/.env
  [[ -f $folder/.env.local ]] && source $folder/.env.local
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _dotenv_source_repo_root
_dotenv_source_repo_root
