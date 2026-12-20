commands_path="$ZSH_CONFIG_DIR/commands"

sources=(
  "compilation.zsh"
  "ai.zsh"
  "utils/arguments.zsh"
  "filesystem.zsh"
  "processes.zsh"
  "makefiles.zsh"
)

for source_file in "${sources[@]}"; do
  if [[ ! -f "$commands_path/$source_file" ]]; then
    echo "Error: $commands_path/$source_file not found."
  else
    source "$commands_path/$source_file"
  fi
done

lazyLoad directory "$HOME/src" "$commands_path/git/index.zsh" "" true
lazyLoad directory "$HOME/Documents/sync" "$commands_path/git/index.zsh" "" true
lazyLoad directory "$HOME/src" "$commands_path/golang.zsh" "" true
lazyLoad directory "$HOME/src" "$commands_path/docker.zsh" "" true
lazyLoad directory "$HOME/src" "$commands_path/github.zsh" "" true
lazyLoad directory "$HOME/src" "$commands_path/devenv/index.zsh" "Lazy load devenv utils" true
lazyLoad directory "$HOME/src/diy-mcus" "$commands_path/arduino.zsh" "Development on diy-mcus" true
lazyLoad directory "$HOME/Documents/sync" "$commands_path/devenv/index.zsh" "Lazy load devenv utils" true

lazyLoad directory "$W_PATH" "$commands_path/kubernetes/index.zsh" "" true
lazyLoad directory "$W_PATH" "$commands_path/azure.zsh" "" true
lazyLoad directory "$W_PATH" "$commands_path/jira.zsh" "" true
lazyLoad directory "$W_PATH" "$commands_path/database.zsh" "" true
lazyLoad directory "$W_PATH" "$commands_path/work/index.zsh" "Lazy load work environment utils" true

# Defer the initial directory check to avoid startup penalty
zsh-defer lazyLoadDeferredCheck

# Background load non-essential aliases with zsh-defer
zsh-defer source "$commands_path/neovim.zsh"
zsh-defer source "$commands_path/searching.zsh"
zsh-defer source "$commands_path/lss.zsh"
zsh-defer source "$commands_path/misc.zsh"
zsh-defer source "$commands_path/python.zsh"
zsh-defer source "$commands_path/js-ts.zsh"
zsh-defer source "$commands_path/lua.zsh"
zsh-defer source "$commands_path/slack.zsh"
zsh-defer source "$commands_path/wezterm.zsh"
zsh-defer source "$commands_path/tui-tools.zsh"
zsh-defer source "$commands_path/dates.zsh"

# Load dash-g.zsh via zsh-defer (aliases work fine, just alias command output is buggy)
zsh-defer source "$commands_path/dash-g.zsh"
