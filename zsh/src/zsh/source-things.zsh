source "$ZSH_PLUGINS_DIR/zsh-defer/zsh-defer.plugin.zsh"
source "$HOME/src/powerlevel10k/powerlevel10k.zsh-theme"
source "$ZSH_CONFIG_DIR/.p10k.zsh"
source "$ZSH_CONFIG_DIR/p10k-segments.zsh"
source "$ZSH_CONFIG_DIR/path-modifiers.zsh"
source "$ZSH_CONFIG_DIR/.env"
# What the global venv's bin/activate sets up, without sourcing it (it spawns
# uname and rehashes). `deactivate` doesn't exist as a result.
export VIRTUAL_ENV="$HOME/.global-py"
export VIRTUAL_ENV_PROMPT=".global-py"
export PATH="$VIRTUAL_ENV/bin:$PATH"
unset PYTHONHOME

source "$ZSH_CONFIG_DIR/tools/lazy-loading.zsh"
source "$ZSH_CONFIG_DIR/tools/compile-large-files.zsh"

source "$ZSH_CONFIG_DIR/plugins.zsh"

# zsh-defer is already loaded above; the rest load after the first prompt.
for plugin_entry in "${(@)ZSH_PLUGINS[2,-1]}"; do
  plugin_fields=(${=plugin_entry})
  zsh-defer source "$ZSH_PLUGINS_DIR/${plugin_fields[1]}/${plugin_fields[4]}"
done
unset plugin_entry plugin_fields

zsh-defer setup_deferred_env
zsh-defer source "$ZSH_CONFIG_DIR/tools/reveal-alias.zsh"
zsh-defer source "$ZSH_CONFIG_DIR/tools/you-should-use.zsh"
zsh-defer source "$ZSH_CONFIG_DIR/tools/dotenv.zsh"
zsh-defer zsh_compile_daily

fpath=("$ZSH_CONFIG_DIR/tools/zh/functions" $fpath)
autoload -Uz zh zhf

source "$ZSH_CONFIG_DIR/commands/index.zsh"
