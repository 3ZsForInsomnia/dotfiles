# Load the new compilation cache system
source "$ZSH_CONFIG_DIR/tools/compilation-cache.zsh"

# Recompiles changed .zsh files at most once a day. The stamp file's age is
# checked with a glob qualifier, so shells later that day pay nothing for it.
function zsh_compile_daily() {
  local stamp="$ZSH_COMP_CACHE_DIR/last-run"
  local -a ran_recently=($stamp(N.mh-24))
  (( ${#ran_recently} )) && return 0

  zsh_compile_with_cache
  : >| "$stamp"
}

# Legacy function for backward compatibility
function compile_large_zsh_files() {
  # Use the new cache-based compilation system
  zsh_compile_startup
}