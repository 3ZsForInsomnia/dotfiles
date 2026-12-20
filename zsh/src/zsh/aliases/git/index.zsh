# Git Aliases and Functions - Main Index
# Sources all git-related functionality

git_dir="${ZSH_CONFIG_DIR}/aliases/git"

# Source FZF helpers first (provides universal FZF configuration)
source "$git_dir/../../tools/fzf-helpers.zsh"

# Source all git modules
source "$git_dir/bisect.zsh"
source "$git_dir/branch.zsh"
source "$git_dir/cherry-pick.zsh"
source "$git_dir/commitizen.zsh"
source "$git_dir/core.zsh"
source "$git_dir/fzf.zsh"
source "$git_dir/merge.zsh"
source "$git_dir/prune.zsh"
source "$git_dir/rebase.zsh"
source "$git_dir/stash.zsh"
source "$git_dir/tags.zsh"
source "$git_dir/wtrees.zsh"

# Initialize git completion cache integration
# This integrates cache updates with git fetch functions
if [[ -f "$ZSH_CONFIG_DIR/completions/utils/_git-completion-integration" ]]; then
  source "$ZSH_CONFIG_DIR/completions/utils/_git-completion-integration"
fi

# Initialize git tag completion
if [[ -f "$ZSH_CONFIG_DIR/completions/utils/_git-tag-completion" ]]; then
  source "$ZSH_CONFIG_DIR/completions/utils/_git-tag-completion"
fi
