# Git Aliases and Functions - Main Index
# Sources all git-related functionality

git_dir="${ZSH_CONFIG_DIR}/commands/git"

# Source FZF helpers first (provides universal FZF configuration)
source "$git_dir/../../tools/fzf-helpers.zsh"

# Source every git file in this folder
for git_file in "$git_dir"/*.zsh(N); do
  [[ $git_file == */index.zsh ]] || source "$git_file"
done
unset git_file

# Initialize git completion cache integration
# This integrates cache updates with git fetch functions
if [[ -f "$ZSH_CONFIG_DIR/completions/utils/_git-completion-integration" ]]; then
  source "$ZSH_CONFIG_DIR/completions/utils/_git-completion-integration"
fi

# Initialize git tag completion
if [[ -f "$ZSH_CONFIG_DIR/completions/utils/_git-tag-completion" ]]; then
  source "$ZSH_CONFIG_DIR/completions/utils/_git-tag-completion"
fi
