# Git data for completions, one `name:description` per line for _describe.
# Read straight from git: local refs are fast enough (~15-30 ms for hundreds of
# branches) that caching would only make the lists stale.

# Local branches by most recent commit, then remote branches by most recent
# commit, skipping remote ones that have a local branch of the same name.
function _git_comp_branches() {
  # One git call for both kinds; each line starts with refs/heads/ or refs/remotes/.
  local format='%(refname)%09%(refname:short):%(committerdate:relative) - %(contents:subject)'
  local -a refs local_lines remote_lines
  local -A is_local
  local line name

  refs=(${(f)"$(git for-each-ref --sort=-committerdate --format=$format refs/heads refs/remotes 2>/dev/null)"})
  local_lines=(${${(M)refs:#refs/heads/*}#*$'\t'})
  for name in ${local_lines%%:*}; do
    is_local[$name]=1
  done

  for line in ${${(M)refs:#refs/remotes/*}#*$'\t'}; do
    name=${line%%:*}
    [[ $name == */HEAD || $name != */* ]] && continue
    (( $+is_local[${name#*/}] )) || remote_lines+=($line)
  done

  print -rl -- $local_lines $remote_lines
}

# Local branches only, by most recent commit.
function _git_comp_local_branches() {
  git for-each-ref --sort=-committerdate --format='%(refname:short):%(committerdate:relative) - %(contents:subject)' refs/heads 2>/dev/null
}

# Tags, newest version first.
function _git_comp_tags() {
  git tag --sort=-version:refname --format='%(refname:short):%(creatordate:short) - %(subject)' 2>/dev/null
}

# The last 1000 commits, newest first.
function _git_comp_commits() {
  git log -1000 --format='%h:%s' 2>/dev/null
}

function _git_comp_remotes() {
  local line
  local -A urls

  for line in ${(f)"$(git remote -v 2>/dev/null)"}; do
    urls[${line%%[[:space:]]*}]=${${line#*[[:space:]]}%%[[:space:]]*}
  done
  for line in ${(k)urls}; do
    print -r -- "$line:$urls[$line]"
  done
}
