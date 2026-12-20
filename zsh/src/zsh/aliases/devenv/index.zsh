function sourceDevEnvStuff() {
  local alias_path="$ZSH_CONFIG_DIR/aliases/devenv"

  local devenv_file
  for devenv_file in "$alias_path"/*.zsh(N); do
    [[ $devenv_file == */index.zsh ]] || source "$devenv_file"
  done
}

sourceDevEnvStuff
