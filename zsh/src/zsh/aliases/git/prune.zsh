### Main Pruning Commands

# Delete local branches whose PRs were merged or closed.
# Picks them in fzf with a PR preview, then asks before deleting;
# answering `e` goes back to edit the selection.
function gprune() {
  if [[ "$1" == "-h" ]]; then
    echo "Usage: gprune"
    echo "Prune local branches for merged PRs (daily cleanup)"
    echo ""
    echo "Process:"
    echo "1. Find local branches with merged PRs"
    echo "2. FZF selection with PR preview"
    echo "3. Confirmation before deletion"
    echo "4. Option to edit selection or cancel"
    return 0
  fi

  echo "Fetching PR data for local branches..."
  _gprune_debug_log "Calling _get_merged_closed_prs_with_local_branches_json"
  local prs_json
  prs_json=$(_get_merged_closed_prs_with_local_branches_json)
  _gprune_debug_log "prs_json length: ${#prs_json}"

  if [[ -z "$prs_json" || "$prs_json" == "[]" ]]; then
    echo "No local branches found for merged or closed PRs."
    return 0
  fi

  _gprune_interactive_workflow "$prs_json"
}

# Delete the local branch for one PR, whatever its state.
# Shows the PR's title, author, and state, then asks first.
#
# $1: PR number
function gprunepr() {
  if [[ "$1" == "-h" ]]; then
    echo "Usage: gprunepr <pr-number>"
    echo "Prune branch for specific PR (any status)"
    echo ""
    echo "Examples:"
    echo "  gprunepr 123    # Delete branch for PR #123"
    return 0
  fi

  if [[ -z "$1" ]]; then
    echo "Error: PR number required"
    return 1
  fi

  local pr_number="$1"
  local pr_json
  pr_json=$(gh pr view "$pr_number" --json number,title,state,headRefName,author,mergedAt 2>/dev/null)

  if [[ -z "$pr_json" ]]; then
    echo "Error: PR #$pr_number not found"
    return 1
  fi

  local branch=$(echo "$pr_json" | jq -r '.headRefName')
  local title=$(echo "$pr_json" | jq -r '.title')
  local state=$(echo "$pr_json" | jq -r '.state')
  local author=$(echo "$pr_json" | jq -r '.author.login')

  if ! git show-ref --verify --quiet "refs/heads/$branch" 2>/dev/null; then
    echo "Branch '$branch' for PR #$pr_number not found locally"
    return 1
  fi

  echo "PR #$pr_number: $title"
  echo "Author: $author"
  echo "State: $state"
  echo "Branch: $branch"
  echo ""
  echo "Delete local branch '$branch'? (y/N)"
  read -r response

  if [[ "$response" =~ ^[Yy]$ ]]; then
    if git branch -D "$branch"; then
      echo "Deleted branch: $branch"
    else
      echo "Failed to delete branch: $branch"
      return 1
    fi
  else
    echo "Cancelled."
  fi
}

### Helper Functions — each independently callable for debugging

function _gprune_format_prs_for_fzf() {
  local prs_json="$1"

  echo "$prs_json" | jq -r '.[] |
    "\(if .state == "MERGED" then "[MERGED]" else "[CLOSED]" end) #\(.number) \(.title) (\(.author.login)) [\(.mergedAt // .createdAt | split("T")[0])] \(.headRefName)"
  '
}

function _gprune_write_json_tmpfile() {
  local prs_json="$1"
  local tmpfile
  tmpfile=$(mktemp "${TMPDIR:-/tmp}/gprune_prs.XXXXXX.json")
  echo "$prs_json" > "$tmpfile"
  echo "$tmpfile"
}

function _gprune_select_with_fzf() {
  local formatted_list="$1"
  local preview_script="$2"
  local json_tmpfile="$3"

  echo "$formatted_list" |
    fzf --multi \
      --reverse \
      --preview="$preview_script {2} {NF} $json_tmpfile" \
      --preview-window="right:60%" \
      --bind="ctrl-a:select-all" \
      --bind="ctrl-d:deselect-all" \
      --header="Tab=select, Ctrl-A=select all, Ctrl-D=deselect all, Enter=confirm, Esc=cancel"
}

function _gprune_extract_branches_from_selection() {
  local selected="$1"
  local branches=()

  while IFS= read -r line; do
    if [[ -n "$line" ]]; then
      branches+=("$(echo "$line" | awk '{print $NF}')")
    fi
  done <<< "$selected"

  echo "${branches[@]}"
}

function _gprune_delete_branches() {
  local branches=("$@")
  local deleted_count=0

  echo ""
  echo "Deleting branches..."
  for branch in "${branches[@]}"; do
    if git branch -D "$branch" 2>/dev/null; then
      echo "✅ Deleted: $branch"
      ((deleted_count++))
    else
      echo "❌ Failed to delete: $branch"
    fi
  done
  echo ""
  echo "Deleted $deleted_count of ${#branches[@]} branches."
}

function _gprune_interactive_workflow() {
  local prs_json="$1"
  local preview_script_path="$ZSH_CONFIG_DIR/previews/git-prune.zsh"

  if [[ ! -x "$preview_script_path" ]]; then
    chmod +x "$preview_script_path"
  fi

  # Write JSON to a temp file so the preview script can read it
  # (avoids ARG_MAX issues and shell quoting problems with large JSON)
  local json_tmpfile
  json_tmpfile=$(_gprune_write_json_tmpfile "$prs_json")
  _gprune_debug_log "JSON written to tmpfile: $json_tmpfile"

  # Ensure cleanup on exit
  trap "rm -f '$json_tmpfile'" EXIT INT TERM

  while true; do
    local formatted_list
    formatted_list=$(_gprune_format_prs_for_fzf "$prs_json")

    if [[ -z "$formatted_list" ]]; then
      echo "No PRs available for pruning."
      return 0
    fi

    echo "Found $(echo "$formatted_list" | wc -l | tr -d ' ') local branch(es) for merged/closed PRs"

    local selected
    selected=$(_gprune_select_with_fzf "$formatted_list" "$preview_script_path" "$json_tmpfile")

    if [[ -z "$selected" ]]; then
      echo "Cancelled."
      return 0
    fi

    local branches_str
    branches_str=$(_gprune_extract_branches_from_selection "$selected")
    local branches_to_delete=(${=branches_str})

    if [[ ${#branches_to_delete[@]} -eq 0 ]]; then
      continue
    fi

    echo ""
    echo "Selected ${#branches_to_delete[@]} branch(es) for deletion:"
    printf '  %s\n' "${branches_to_delete[@]}"
    echo ""
    echo "Delete these branches? (y/N/e)"
    echo "  y - Yes, delete all selected branches"
    echo "  N - No, cancel completely"
    echo "  e - Edit selection (back to FZF)"

    read -r response
    case "$response" in
    [Yy])
      _gprune_delete_branches "${branches_to_delete[@]}"
      return 0
      ;;
    [Ee])
      echo "Returning to selection..."
      continue
      ;;
    *)
      echo "Cancelled."
      return 0
      ;;
    esac
  done
}

### PR Data: fetching pull request data from GitHub for local branches

# Fetches pull request data from GitHub for local branches
# that have been merged or closed. Uses a single GraphQL query to minimize API calls.
#
# Each function is independently callable for debugging:
#   _gprune_get_local_branches
#   _gprune_build_graphql_query <repo> <branch1> <branch2> ...
#   _gprune_fetch_pr_data <graphql_query>
#   _gprune_parse_pr_results <raw_json>
#   _get_merged_closed_prs_with_local_branches_json  (composed pipeline)

function _gprune_debug_log() {
  if [[ -n "$DEBUG_GPRUNE" ]]; then
    echo "[DEBUG] $*" >&2
  fi
}

function _gprune_get_repo() {
  gh repo view --json owner,name --jq '.owner.login + "/" + .name' 2>/dev/null
}

function _gprune_get_local_branches() {
  git for-each-ref --format='%(refname:short)' refs/heads/ \
    | rg -I -N -v "^($GIT_MAIN_BRANCH)$"
}

function _gprune_build_graphql_query() {
  local repo="$1"
  shift
  local branches=("$@")

  if [[ ${#branches[@]} -eq 0 ]]; then
    echo ""
    return 1
  fi

  local query="query {"
  local alias_name
  for branch in "${branches[@]}"; do
    alias_name=$(echo "$branch" | tr -c 'a-zA-Z0-9_' '_')
    query+="
      ${alias_name}: search(query: \"repo:${repo} is:pr head:\\\"${branch}\\\" is:closed\", type: ISSUE, first: 1) {
        nodes {
          ... on PullRequest {
            number
            title
            state
            headRefName
            author { login }
            mergedAt
            createdAt
            body
            labels(first: 10) { nodes { name } }
            assignees(first: 5) { nodes { login } }
            reviews(first: 5) { nodes { author { login } state } }
            statusCheckRollup: commits(last: 1) {
              nodes {
                commit {
                  statusCheckRollup { state }
                }
              }
            }
          }
        }
      }
    "
  done
  query+="}"

  echo "$query"
}

function _gprune_fetch_pr_data() {
  local graphql_query="$1"

  if [[ -z "$graphql_query" ]]; then
    echo ""
    return 1
  fi

  gh api graphql -f query="$graphql_query" 2>&1
}

function _gprune_parse_pr_results() {
  local raw_json="$1"

  if [[ -z "$raw_json" ]]; then
    echo "[]"
    return 0
  fi

  local parsed
  parsed=$(echo "$raw_json" | jq -c '[(.data // {}) | to_entries[] | .value.nodes[] | select(. != null)]' 2>&1)

  if [[ -z "$parsed" || "$parsed" == "null" ]]; then
    echo "[]"
  else
    echo "$parsed"
  fi
}

# Composed pipeline — calls each step in sequence.
function _get_merged_closed_prs_with_local_branches_json() {
  _gprune_debug_log "Getting repository info"
  local repo
  repo=$(_gprune_get_repo)
  _gprune_debug_log "Repository: $repo"

  if [[ -z "$repo" ]]; then
    echo "Error: Could not determine GitHub repository." >&2
    return 1
  fi

  _gprune_debug_log "Getting local branches (excluding $GIT_MAIN_BRANCH)"
  local local_branches
  local_branches=(${(f)"$(_gprune_get_local_branches)"})
  _gprune_debug_log "Found ${#local_branches[@]} local branches: ${local_branches[*]}"

  if [[ ${#local_branches[@]} -eq 0 ]]; then
    echo "[]"
    return 0
  fi

  _gprune_debug_log "Constructing GraphQL query for ${#local_branches[@]} branches"
  local graphql_query
  graphql_query=$(_gprune_build_graphql_query "$repo" "${local_branches[@]}")
  _gprune_debug_log "GraphQL query constructed (first 500 chars): ${graphql_query:0:500}"

  _gprune_debug_log "Executing GraphQL query via gh api"
  local result_json
  result_json=$(_gprune_fetch_pr_data "$graphql_query")
  _gprune_debug_log "result_json (first 500 chars): ${result_json:0:500}"

  _gprune_debug_log "Processing result_json with jq"
  local final_json
  final_json=$(_gprune_parse_pr_results "$result_json")
  _gprune_debug_log "final_json: $final_json"

  echo "$final_json"
}
