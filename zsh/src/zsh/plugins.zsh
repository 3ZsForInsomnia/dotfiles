# Third-party zsh plugins, in load order. Each entry is:
#   <name> <github owner/repo> <branch> <file to source> [commit sha]
# A sha pins the plugin to that commit; without one it tracks the branch.
# `zsh-plugins install` clones them into $ZSH_PLUGINS_DIR/<name>, and
# `zsh-plugins update` updates them. Startup only sources them.
ZSH_PLUGINS=(
  "zsh-defer romkatv/zsh-defer master zsh-defer.plugin.zsh"
  # Highlighting wraps widgets, so it loads before autosuggestions, which binds
  # its own once (ZSH_AUTOSUGGEST_MANUAL_REBIND in .zshrc) instead of every prompt.
  "fast-syntax-highlighting zdharma-continuum/fast-syntax-highlighting master fast-syntax-highlighting.plugin.zsh"
  "zsh-autosuggestions zsh-users/zsh-autosuggestions master zsh-autosuggestions.zsh"
  "zsh-you-should-use MichaelAquilina/zsh-you-should-use master you-should-use.plugin.zsh"
  "zshmarks jocelynmallon/zshmarks master zshmarks.plugin.zsh"
  "nx-completion jscutlery/nx-completion main nx-completion.plugin.zsh"
)

# Installed and updated like the rest, but not loaded at startup.
ZSH_PLUGINS_ON_DEMAND=(
  "zsh-vi-mode jeffreytse/zsh-vi-mode master zsh-vi-mode.plugin.zsh"
)
