# zmodload zsh/zprof

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH_CACHE_DIR="$XDG_CACHE_HOME/zsh/zcompcache"

fpath=("$ZSH_CONFIG_DIR/completions" $ZSH_CONFIG_DIR/completions/*(N/) $fpath)
zmodload zsh/complist
skip_global_compinit=1
autoload -Uz is-at-least

autoload -Uz compinit
# -C reads the existing dump without checking for new completion files or
# running compaudit. `zsh-plugins` and `reload-completions` delete the dump when
# completions change, so the next compinit rebuilds it.
compinit -C -d "${ZSH_COMPDUMP}"

export HISTFILE="$XDG_STATE_HOME/zsh/history"
export HISTSIZE=1000000000
export SAVEHIST=1000000000

# Max available without sudo
ulimit -n 10240

setopt EXTENDED_HISTORY
setopt hist_ignore_dups
setopt hist_ignore_all_dups
setopt share_history
setopt append_history

setopt auto_pushd
setopt pushd_ignore_dups
setopt auto_cd

setopt noflowcontrol
setopt longlistjobs
setopt notify
setopt completeinword
setopt extended_glob

export CORRECT_IGNORE_FILE='dotfiles|.*|test'
setopt correct_all
alias git='nocorrect git'
setopt no_beep
ZSH_DISABLE_COMPFIX=true

function fancy_history_widget() {
  BUFFER=$(
    \history -r 1 | awk '{$1=""; print substr($0,2)}' |
      fzf --reverse \
        --prompt="History> " \
        --preview '~/src/zsh/tools/pretty-hist-preview.zsh {}'
  )
  CURSOR=$#BUFFER
  zle reset-prompt
}

zle -N fancy_history_widget
bindkey '^R' fancy_history_widget

# Bind Home/End keys
bindkey "^[[H" beginning-of-line # Home
bindkey "^[[F" end-of-line       # End

# Bind Alt + Arrow keys for word-wise navigation
bindkey "^[[1;3D" backward-word  # Alt+LeftArrow
bindkey "^[[1;3C" forward-word   # Alt+RightArrow

# Custom word-wise deletion
bindkey "^[d" backward-delete-word # Alt+d (deletes word backward)
bindkey "^[c" delete-word          # Alt+c (deletes word forward)

export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#ff00ff,bg=cyan,bold,underline"
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
# Bind autosuggest widgets once at load, not on every prompt; that rebinding was
# most of the per-command lag. Run _zsh_autosuggest_bind_widgets after loading
# anything that wraps widgets later.
export ZSH_AUTOSUGGEST_MANUAL_REBIND=1

source "$ZSH_CONFIG_DIR/source-things.zsh"

# Initialize compilation cache system early
# This will handle .zcompdump and other file compilation intelligently
{
  source "$ZSH_CONFIG_DIR/tools/compilation-cache.zsh"
  # Compile .zcompdump and other files if needed
  [[ -f "$ZSH_COMPDUMP" ]] && {
    [[ ! -f "$ZSH_COMPDUMP.zwc" || "$ZSH_COMPDUMP" -nt "$ZSH_COMPDUMP.zwc" ]] && zcompile "$ZSH_COMPDUMP"
  }
} &!

zstyle ':completion:*' menu select

# Restrict _files matches to non-directories when invoked via the
# _comp_files_no_dirs helper. This counteracts zsh-autocomplete's global
# file-patterns zstyle so that `_alternative 'files:files:_comp_files_no_dirs'
# 'directories:directories:_directories'` produces cleanly separated groups.
zstyle ':completion:*:files-no-dirs:*' file-patterns '%p(#q-^/):globbed-files'

# Completion styling - show descriptions properly
zstyle ':completion:*' format '%B-- %d --%b'
zstyle ':completion:*:descriptions' format '%B-- %d --%b'
zstyle ':completion:*:warnings' format '%BNo matches found%b'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' verbose yes
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
# Show descriptions on separate line
zstyle ':completion:*' auto-description 'specify: %d'

# Rebuilds the completion dump, picking up new or changed completion files
alias reload-completions='rm -f "$ZSH_COMPDUMP" "$ZSH_COMPDUMP.zwc" && autoload -U compinit && compinit -d "$ZSH_COMPDUMP"'

# Load help system
zsh-defer source "$ZSH_CONFIG_DIR/tools/help/main.zsh" 2>/dev/null

# zprof
