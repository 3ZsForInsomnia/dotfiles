#!/usr/bin/env zsh

# Git worktree preview for FZF
# Usage: git-wtrees.zsh <worktree-path>
# Shows branch status (incl. ahead/behind) and the working-tree diff.

source "${0:h}/utils/common.zsh"

local wt="$1"

if [[ -z "$wt" ]]; then
  echo "❌ No worktree path specified"
  exit 1
fi

if [[ ! -d "$wt" ]]; then
  echo "❌ Directory not found: $wt"
  exit 1
fi

# Branch, upstream, ahead/behind, and dirty files at a glance.
_preview_header "📊" "Status:"
git -C "$wt" -c color.status=always status --short --branch 2>/dev/null || echo "Not a git repository"
echo ""

# Working-tree changes vs HEAD (includes staged changes).
_preview_header "📝" "Changes (git diff HEAD):"
if git -C "$wt" diff HEAD --quiet 2>/dev/null; then
  echo "  (clean — no uncommitted changes)"
else
  git -C "$wt" --no-pager diff HEAD --stat --color=always 2>/dev/null
  echo ""
  git -C "$wt" --no-pager diff HEAD --color=always 2>/dev/null
fi
