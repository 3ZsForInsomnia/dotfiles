# Small Jira and Confluence helpers on Atlassian's CLI (acli). Site URLs and
# credentials come from the gitignored .env.

# Statuses
export jira_open="Open"
export jira_blocked="Blocked"
export jira_doing="In Progress"
export jira_rev="Code Review"
export jira_qa="QA Review"
export jira_done="Done"

# Issue link types, as Jira names them from the linked ticket's side
export jira_blocked_by="is blocked by"
export jira_relates="relates to"

# Moving a ticket into these statuses warns first if it has open blockers.
jira_statuses_needing_unblocked=("$jira_doing" "$jira_rev")

alias myJira='acli jira workitem search --jql "assignee = currentUser() AND statusCategory != Done ORDER BY updated DESC"'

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

# Runs a JQL search through the REST API, which (unlike acli) can return links.
function _jira_search() {
  local jql=$1
  local fields=$2
  local encoded_jql
  encoded_jql=$(jq -rn --arg q "$jql" '$q | @uri')

  _jira_api GET "/rest/api/3/search/jql?jql=$encoded_jql&fields=$fields&maxResults=100"
}

# jq: the linked tickets of one issue with a given link type, as key/status/summary.
# Blockers that are already done are left out.
_JIRA_LINKED_JQ='
  [.fields.issuelinks[]?
    | select(.type.inward == $link_type or .type.outward == $link_type)
    | (.inwardIssue // .outwardIssue)
    | select(($link_type != $blocked_by) or (.fields.status.statusCategory.key != "done"))
    | "\(.key)\t\(.fields.status.name)\t\(.fields.summary)"]
  | .[]'

# Prints a ticket's linked tickets of one type, under a heading, if there are any.
function _jira_print_links() {
  local issue_json=$1
  local link_type=$2
  local heading=$3
  local rows
  rows=$(jq -r --arg link_type "$link_type" --arg blocked_by "$jira_blocked_by" "$_JIRA_LINKED_JQ" <<<"$issue_json")

  [[ -z $rows ]] && return 0

  print "\n$heading:"
  column -t -s $'\t' <<<"$rows" | sed 's/^/  /'
}

function _jira_open_blockers() {
  local issue_id=$1
  local issue_json
  issue_json=$(_jira_api GET "/rest/api/3/issue/$issue_id?fields=issuelinks") || return 1

  jq -r --arg link_type "$jira_blocked_by" --arg blocked_by "$jira_blocked_by" "$_JIRA_LINKED_JQ" <<<"$issue_json"
}

function viewJiraTicket() {
  local issue_id=$1

  if [[ -z $issue_id ]]; then
    echo "Usage: viewJiraTicket <issue_id>"
    return 1
  fi

  acli jira workitem view "$issue_id" --fields summary,status,assignee,description || return 1

  local issue_json
  issue_json=$(_jira_api GET "/rest/api/3/issue/$issue_id?fields=issuelinks") || return 1
  _jira_print_links "$issue_json" "$jira_blocked_by" "Blocked by (open)"
  _jira_print_links "$issue_json" "$jira_relates" "Related"

  print
  acli jira workitem comment list --key "$issue_id" --limit 5 --order "-created"
}

# jq: one row per ticket, with its open blockers listed at the end.
_JIRA_TICKET_ROWS_JQ='
  .issues[]
  | [.fields.issuelinks[]?
      | select(.type.inward == $blocked_by and .inwardIssue and .inwardIssue.fields.status.statusCategory.key != "done")
      | .inwardIssue.key] as $blockers
  | [.key, .fields.status.name, (.fields.assignee.displayName // "-"), .fields.summary[0:60],
     (if ($blockers | length) > 0 then "BLOCKED by " + ($blockers | join(", ")) else "" end)]
  | @tsv'

# Lists the project's tickets matching a status condition, filtered to a board's
# label. The label defaults to $JIRA_BOARD_LABEL; "all" drops the filter.
function _jira_list_tickets() {
  local status_condition=$1
  local label=${2:-$JIRA_BOARD_LABEL}
  local jql="project in ($JIRA_PROJECTS) AND $status_condition"
  [[ -n $label && $label != all ]] && jql+=" AND labels = \"$label\""

  _jira_search "$jql ORDER BY updated DESC" "summary,status,assignee,issuelinks" |
    jq -r --arg blocked_by "$jira_blocked_by" "$_JIRA_TICKET_ROWS_JQ" |
    column -t -s $'\t'
}

# Usage: viewOpenTickets [label|all]
function viewOpenTickets() {
  _jira_list_tickets "status = \"$jira_open\"" "$1"
}

# Tickets that are underway: neither Open nor done. Usage: viewActiveTickets [label|all]
function viewActiveTickets() {
  _jira_list_tickets "statusCategory != Done AND status != \"$jira_open\"" "$1"
}

function viewCurrentTicket() {
  local ticket_id
  ticket_id=$(_jira_ticket_from_branch) || return 1

  viewJiraTicket "$ticket_id"
}

# Opens a ticket in the browser; defaults to the current branch's ticket.
function openTicket() {
  local ticket_id=$1
  if [[ -z $ticket_id ]]; then
    ticket_id=$(_jira_ticket_from_branch) || return 1
  fi

  acli jira workitem view "$ticket_id" --web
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

  _jira_confirm_unblocked "$issue_id" "$issue_status" || return 1
  acli jira workitem transition --key "$issue_id" --status "$issue_status" --yes
}

# Asks before moving a ticket with open blockers into a status that means work
# is underway. Moves into other statuses, or of unblocked tickets, go through.
function _jira_confirm_unblocked() {
  local issue_id=$1
  local issue_status=$2

  (( ${jira_statuses_needing_unblocked[(Ie)$issue_status]} )) || return 0

  local blockers
  blockers=$(_jira_open_blockers "$issue_id") || return 1
  [[ -z $blockers ]] && return 0

  print "$issue_id is blocked by:"
  column -t -s $'\t' <<<"$blockers" | sed 's/^/  /'
  read -q "?Move it to $issue_status anyway? [y/N] "
  local answer=$?
  print

  return $answer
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
