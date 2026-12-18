  source "$ZSH_CONFIG_DIR/utils/git-pr-utils.zsh"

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
  local preview_script_path="$ZSH_CONFIG_DIR/previews/git-prune-preview.zsh"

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
