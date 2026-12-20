function sourceDevEnvStuff() {
  local commands_path="$ZSH_CONFIG_DIR/commands/devenv"

  local devenv_file
  for devenv_file in "$commands_path"/*.zsh(N); do
    [[ $devenv_file == */index.zsh ]] || source "$devenv_file"
  done
}

sourceDevEnvStuff
