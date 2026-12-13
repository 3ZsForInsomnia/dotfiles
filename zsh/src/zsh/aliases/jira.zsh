# Small Jira and Confluence helpers on Atlassian's CLI (acli). Site URLs and
# credentials come from the gitignored .env.

# Statuses
export jira_open="Open"
export jira_blocked="Blocked"
export jira_doing="In Progress"
export jira_rev="Code Review"
export jira_qa="QA Review"
export jira_done="Done"

# Issue link types
export jira_relates=" relates to "
export jira_blocks=" blocks "
export jira_blocked_by=" is blocked by "
export jira_depends_on=" depends on "
export jira_fixes=" fixes "
export jira_done_before=" has to be done before "
export jira_done_after=" has to be done after "

alias myJira='acli jira workitem search --jql "assignee = currentUser() AND statusCategory != Done ORDER BY updated DESC"'
alias jiraopen='acli jira workitem search --jql "project in ($JIRA_PROJECTS) AND status = \"$jira_open\" ORDER BY updated DESC"'

function _jira_ticket_from_branch() {
  local branch
  branch=$(git branch --show-current) || return 1

  if [[ $branch =~ '[A-Z][A-Z0-9]+-[0-9]+' ]]; then
    print -r -- "$MATCH"
    return 0
  fi

  print -u2 "Current branch '$branch' doesn't contain a Jira ticket key (like ABC-123)"
  return 1
}

# Calls Jira's REST API for the few things acli can't do.
function _jira_api() {
  local method=$1
  local endpoint=$2
  local body=$3

  curl -fsS -u "$WORK_EMAIL:$JIRA_API_TOKEN" -X "$method" \
    -H 'Content-Type: application/json' ${body:+--data "$body"} \
    "$JIRA_BASE_URL$endpoint"
}

function viewJiraTicket() {
  local issue_id=$1

  if [[ -z $issue_id ]]; then
    echo "Usage: viewJiraTicket <issue_id>"
    return 1
  fi

  acli jira workitem view "$issue_id" --fields summary,status,assignee,description &&
    acli jira workitem comment list --key "$issue_id" --limit 5 --order "-created"
}

function viewCurrentTicket() {
  local ticket_id
  ticket_id=$(_jira_ticket_from_branch) || return 1

  viewJiraTicket "$ticket_id"
}

function viewUsersTickets() {
  local assignee=$1

  if [[ -z $assignee ]]; then
    echo "Usage: viewUsersTickets <email>"
    return 1
  fi

  acli jira workitem search --jql "assignee = \"$assignee\" AND status in (\"$jira_open\", \"$jira_doing\", \"$jira_blocked\", \"$jira_rev\") ORDER BY updated DESC"
}

function assignTicket() {
  local issue_id=$1
  local assignee=$2

  if [[ -z $issue_id || -z $assignee ]]; then
    echo "Usage: assignTicket <issue_id> <email>"
    return 1
  fi

  acli jira workitem assign --key "$issue_id" --assignee "$assignee"
}

function assignMe() {
  local issue_id=$1

  if [[ -z $issue_id ]]; then
    echo "Usage: assignMe <issue_id>"
    return 1
  fi

  assignTicket "$issue_id" "@me"
}

# acli can remove watchers but not add them, so this goes through the REST API.
function watchTicket() {
  local issue_id=$1

  if [[ -z $issue_id ]]; then
    echo "Usage: watchTicket <issue_id>"
    return 1
  fi

  local account_id
  account_id=$(_jira_api GET /rest/api/3/myself | jq -r .accountId) || return 1

  _jira_api POST "/rest/api/3/issue/$issue_id/watchers" "\"$account_id\""
}

# With no comment text, opens $EDITOR to write one.
function commentOn() {
  local issue_id=$1
  shift
  local comment="$*"

  if [[ -z $issue_id ]]; then
    echo "Usage: commentOn <issue_id> [comment]"
    return 1
  fi

  if [[ -z $comment ]]; then
    acli jira workitem comment create --key "$issue_id" --editor
    return
  fi

  acli jira workitem comment create --key "$issue_id" --body "$comment"
}

function moveTicketTo() {
  local issue_id=$1
  local issue_status=$2

  if [[ -z $issue_id || -z $issue_status ]]; then
    echo "Usage: moveTicketTo <issue_id> <status>"
    return 1
  fi

  acli jira workitem transition --key "$issue_id" --status "$issue_status" --yes
}

# With no status, picks one of the common ones with fzf.
function moveCurrentTicketTo() {
  local ticket_id
  ticket_id=$(_jira_ticket_from_branch) || return 1

  local issue_status=$1
  if [[ -z $issue_status ]]; then
    issue_status=$(printf "%s\n" "$jira_doing" "$jira_rev" "$jira_qa" | fzf --prompt="Move $ticket_id to: ")
  fi

  if [[ -z $issue_status ]]; then
    echo "No status selected."
    return 1
  fi

  echo "Moving $ticket_id to $issue_status..."
  moveTicketTo "$ticket_id" "$issue_status"
}

alias moveCurrTicketToReview='moveCurrentTicketTo "$jira_rev"'
alias moveCurrTicketToQA='moveCurrentTicketTo "$jira_qa"'
alias moveCurrTicketToInProgress='moveCurrentTicketTo "$jira_doing"'

# Saves a Confluence page's storage-format JSON, named after its title.
function getConfluenceDoc() {
  local doc_id=$1
  local base_path="$W_PATH/platform/confluence"
  local download_location="$base_path/$doc_id.json"

  curl -fsS -u "$WORK_EMAIL:$JIRA_API_TOKEN" \
    "$CONFLUENCE_URL/rest/api/content/$doc_id?expand=body.storage" >"$download_location" || return 1

  local title
  title=$(jq -r '.title' "$download_location" | tr ' /:' '_' | tr -cd '[:alnum:]_-.')
  local new_location="$base_path/${title}.json"

  mv "$download_location" "$new_location"
  echo "Saved as $new_location"
}
