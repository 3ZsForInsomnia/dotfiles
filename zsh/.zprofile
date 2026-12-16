# Homebrew's environment, written out instead of `eval "$(brew shellenv)"` so a
# login doesn't spawn brew. If Homebrew changes what `brew shellenv` prints,
# update this to match.
if [[ $OSTYPE == darwin* ]]; then
  export HOMEBREW_PREFIX="/opt/homebrew"
  export HOMEBREW_CELLAR="/opt/homebrew/Cellar"
  export HOMEBREW_REPOSITORY="/opt/homebrew"
  # Completions for brew-installed tools (gh, git, docker, ...)
  fpath[1,0]="/opt/homebrew/share/zsh/site-functions"
  export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}"
  export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
fi

# What `pyenv init --path` sets up, without spawning pyenv on every login. It
# also ran `pyenv rehash`; pyenv rehashes on its own after installs, and
# `pyenv rehash` by hand fixes a missing shim.
export PYENV_ROOT="$XDG_DATA_HOME/pyenv"
export PATH="$PYENV_ROOT/shims:$PATH"

export CARGO_HOME="$XDG_DATA_HOME/cargo"
export RUSTUP_HOME="$XDG_DATA_HOME/rustup"
[ -f "$CARGO_HOME/env" ] && . "$CARGO_HOME/env"

export GOPATH=$XDG_DATA_HOME/go/

export KUBECONFIG="$XDG_CONFIG_HOME/kube/config"
export RIPGREP_CONFIG_PATH=$XDG_CONFIG_HOME/ripgrep

[ -f "$ZSH_CONFIG_DIR/.env" ] && source "$ZSH_CONFIG_DIR/.env"

export PATH="/opt/homebrew/bin:$GOPATH/bin:$CARGO_HOME/bin:$XDG_BIN_HOME:$PYENV_ROOT/bin:$NPM_PACKAGES/bin:$XDG_CODE_HOME/neovim/build/bin:/opt/homebrew/opt/postgresql@12/bin:$PATH"
