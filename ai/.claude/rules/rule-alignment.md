---
paths:
  - "**/.claude/rules/**"
---

# Keeping Personal and Work Rules Aligned

Two rule sets cover much of the same ground: personal rules in
`~/src/dotfiles/ai/.claude/rules/` and the platform team's in
`~/src/work/platform/.claude/rules/`. Both load in work sessions, so when they disagree,
which one gets followed is unpredictable.

- After editing a rule in either set, find its counterpart in the other (same topic,
  usually the same file name) and propose the matching edit in the same turn. Personal
  edits apply once approved. Platform edits need a PR, so offer to add the edit to one, or
  note it as pending.
- Port the general point, not the setting: platform's tools, paths, and commands stay out
  of personal rules, and personal-only preferences stay out of platform's.
- Skip the counterpart edit for a deliberate difference listed here:
  - (none recorded yet)
