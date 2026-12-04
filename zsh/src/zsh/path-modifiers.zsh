##
## Helpers
##

######################
# Global variables   #
######################

export CRON_LOG="$HOME/.local/state/cron/cron.log"

export LESSHISTFILE="$XDG_STATE_HOME/less/history"
export PYTHON_HISTORY="$XDG_STATE_HOME/python/history"
export PSQL_HISTORY="$XDG_STATE_HOME/psql/history"
export PGPASSFILE="$XDG_DATA_HOME/psql/.pgpass"
export BOOKMARKS_FILE="$XDG_DATA_HOME/bookmarks/.bookmarks"
export GIT_CONFIG_GLOBAL="$XDG_CONFIG_HOME/git/.gitconfig"
export LPASS_HOME="$XDG_DATA_HOME/lpass"
export LPASS_AGENT_TIMEOUT=$((7 * 24 * 60 * 60)) # 7 days in seconds
export WGETRC="$XDG_CONFIG_HOME/wget/wgetrc"
export ARDUINO_CONFIG_FILE="$XDG_CONFIG_HOME/arduino-cli/arduino-cli.yaml"

export AZURE_CONFIG_DIR="$XDG_CONFIG_HOME/azure"
export KUBECONFIG="$XDG_CONFIG_HOME/kube/config"
export KUBECACHEDIR="$XDG_CACHE_HOME/kube"
export ASDF_DATA_DIR="$XDG_DATA_HOME/asdf"
export ASDF_CONFIG_FILE="$XDG_CONFIG_HOME/asdf/asdfrc"
# Every kubelogin is brew's, which kubectl runs for AKS: asdf installs
# infrastructure's pinned one too, which would shadow it everywhere else.
export ASDF_KUBELOGIN_VERSION=system
# Docker stays in ~/.docker: Docker Desktop ignores DOCKER_CONFIG and keeps
# installing CLI plugins (e.g. docker-pass) and MCP Toolkit state there.

export FZF_DEFAULT_COMMAND='fd -H --type f'
export FZF_DEFAULT_OPTS='--height 80% --layout=reverse --border --bind "ctrl-d:preview-down" --bind "ctrl-u:preview-up"'

export FX_THEME=6

export W_PATH="$XDG_CODE_HOME/work"

# Source language-specific environment configurations
source "$ZSH_CONFIG_DIR/language-environments.zsh"

######################
# Essential Tools    #
######################

export RIPGREP_CONFIG_PATH=$XDG_CONFIG_HOME/ripgrep
export OLLAMA_MODELS="$XDG_DATA_HOME/ollama/models"
# One warm local model is shared by CodeCompanion + minuet. OLLAMA_CONTEXT_LENGTH
# must match the num_ctx CodeCompanion requests (M.local_num_ctx in
# config/codecompanion/models.lua) or Ollama loads a second instance and OOMs.
# Flash attention + q8_0 KV cache keep the 16k window within the RAM budget.
# NOTE: brew-services (launchd) does NOT inherit shell exports -- to apply to the
# running service also run, once per boot:
#   for v in OLLAMA_CONTEXT_LENGTH=16384 OLLAMA_FLASH_ATTENTION=1 OLLAMA_KV_CACHE_TYPE=q8_0; do
#     launchctl setenv ${v%%=*} ${v#*=}; done && brew services restart ollama
export OLLAMA_CONTEXT_LENGTH=16384
export OLLAMA_FLASH_ATTENTION=1
export OLLAMA_KV_CACHE_TYPE=q8_0
export PGUSER="postgres"
export JIRA_BROWSER="google-chrome"

######################
# Path modifiers     #
######################

typeset -U path # Ensures unique entries
path=(
  "$ASDF_DATA_DIR/shims"
  "$JAVA_HOME"
  "/opt/homebrew/bin"
  "$GOPATH/bin"
  "/Applications/WezTerm.app/Contents/MacOS"
  "$CARGO_HOME/bin"
  "$XDG_BIN_HOME"
  "$PYENV_ROOT/bin"
  "$NPM_PACKAGES/bin"
  "$XDG_CODE_HOME/neovim/build/bin"
  "/opt/homebrew/opt/postgresql@12/bin"
  "$kubediff"
  $path
)
export PATH

function setup_deferred_env() {
  # History and cache files
  export LESSHISTFILE="$XDG_STATE_HOME/less/history"
  export PYTHON_HISTORY="$XDG_STATE_HOME/python/history"
  export PSQL_HISTORY="$XDG_STATE_HOME/psql/history"
  export PGPASSFILE="$XDG_DATA_HOME/psql/.pgpass"
  export BOOKMARKS_FILE="$XDG_DATA_HOME/bookmarks/.bookmarks"

  # Config paths
  export AZURE_CONFIG_DIR="$XDG_CONFIG_HOME/azure"
  export KUBECONFIG="$XDG_CONFIG_HOME/kube/config"
  export KUBECACHEDIR="$XDG_CACHE_HOME/kube"
  export RIPGREP_CONFIG_PATH="$XDG_CONFIG_HOME/ripgrep"

  # Java related
  export JARS="$XDG_CODE_HOME/java_jars"
  export SCHEMASPY_LOCATION="$JARS/schemaspy/schemaspy.jar"
  export POSTGRES_JDBC_LOCATION="$JARS/postgres/postgres.jar"

  # Less commonly used env vars
  export LPASS_HOME="$XDG_DATA_HOME/lpass"
  export LUA_PATH="$HOME/.luarocks/share/lua/5.1/?.lua;/usr/local/share/lua/5.1/?.lua;$XDG_CONFIG_HOME/luarocks/?.lua;"
  export LUAROCKS_CONFIG="$XDG_CONFIG_HOME/luarocks/config.lua"
  export DASHT_DOCSETS_DIR="$HOME/.local/share/Zeal/Zeal/docsets/"

  ######################
  # OS specific items  #
  ######################

  if [[ $(uname) == "Darwin" ]]; then
    export MY_SYSTEM="mac"
    export BROWSER="google-chrome"
  elif [[ "$(expr substr $(uname -s) 1 5)" == "Linux" ]]; then
    export MY_SYSTEM="linux"
    export BROWSER="google-chrome"
  else
    export MY_SYSTEM="windows"
    # Required for opening browser in WSL
    export BROWSER=wslview
  fi
}
