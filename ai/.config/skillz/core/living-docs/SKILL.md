---
name: living-docs
description: "How to create, keep current, and hand off the living doc Zach and Claude share for multi-step work: what it holds, how much detail, when to update it, and how to record decisions, changed decisions, PR order, and dependencies. Use whenever creating a living doc, picking one up at the start of a session, or updating one (`planning-doc-*.md` in Zach's notes repo)."
user-invocable: true
---

# Living docs

A living doc is our shared record of one project, or close to one: what we discussed, what we're building and care about, what we decided and why, and ideas for what's next. Zach owns it, since it lives in his notes repo and he's responsible for what Claude produces, but in practice Claude maintains most of it, and it's mainly a resource for the two of us. Zach sometimes keeps it open and walks through it while we talk. Afterward, it stays as his reference for how the project was actually built.

Think of it as a save game. A new chat should be able to load it and pick up where we left off with minimal additional searching: not re-finding or re-proving what the doc already says. Treat the next session like royalty, the way you'd set out the electrolytes before a night of drinking.

Planning happens in the living doc as freely as recording does. Updating it never pauses implementation on its own; the usual reasons to stop still apply (something badly wrong or unexpected, a decision that's Zach's).

A living doc is not an implementation plan in the Centro sense (`authoring-plans`, `docs/10-19-architecture/17-plans`). That plan is a shareable artifact describing what an upcoming PR stack will do, a sort of mini-ADR for one feature. A plan can be created or updated from what's in a living doc; it never replaces the doc.

## Where it lives

- Work: `planning-doc-<branch>.md` (`/` becomes `-`; a ticket ID or topic before a branch exists), in `~/Documents/sync/1 - Work/10 - Projects/10.00 - Small work/`. The exception is an epic-sized project: one whose folder under `10 - Projects/` has a `milestones.md`, that is being planned with `milestone-authoring`, or that Zach says it belongs to. Its doc goes in that project's folder. Ask only when it's genuinely unclear which applies.
- Personal: `planning-doc-<topic>.md`, in `~/Documents/sync/0 - Personal/01 - Projects/<project>/`. If the project has no folder there yet, propose one.

## What it holds

- **Status**, at the top: the date, what's open, what's next. Kept true on every update.
- **Handoff:** the next step; the working state (worktrees, branches, PRs by number, what's checked out); commands worth rerunning, with timings; gotchas hit; anything unexplained.
- **Goal.**
- **Decided:** each decision with its reason.
- **Decided against:** what was rejected or removed, and why.
- **Deviations** from anything agreed or documented (a ticket, an implementation plan, what product or other devs expect), labelled as deviations however short the entry.
- **PR order and dependencies** (see below).
- **Open questions,** each with who could answer it, when that's known.
- **Done.**
- **The current working mode.**

Sections can be added when the work needs them; drop ones that stay empty.

## How much detail

Enough that nothing important has to be rediscovered. A reader without the chat should understand each decision as precisely as it was made, reason included. The common failure is a definition compressed until part of its meaning is gone: "detectors find problems" where the decision was "detectors gather information, problems and state alike". Write decisions at the precision they were stated.

Beyond decisions, record how things were done when it's non-obvious: the approach that worked, the commands, what was tried and dropped. Point to where things are (a file, a branch, a PR) so the next session knows where to look, without pasting source to spare it a search. Example code for an idea under discussion is fine. Include the evidence behind a claim when a later session might otherwise doubt it and redo the work. Leave out micro-decisions nobody would miss.

## When to update

Update in the same step as the event, not at a later checkpoint:

- at each commit (not each push: pushes are batched because Keeper reviews every one);
- when a decision is made or changed;
- when PR order or a dependency changes;
- when Zach and Claude seem to disagree, or Claude suspects its own work or context is going wrong (mistakes piling up, a claim it can't back, signs of a degraded context);
- when a chat looks about to end or its context is near compaction.

## Changes and corrections

Fix content that has become wrong in place; never leave it beside newer text that contradicts it. A changed decision keeps a short trace (what it was, what it is now, and why), as deep as it's interesting. For changes forced by what was found (a framework limit, a problem in existing code, a requirement that turns out impossible or needlessly difficult), record what was learned when it's worth explaining.

The contents are Zach's to discuss as much as Claude's: raise substantive changes rather than making them silently.

## PR order and dependencies

- Number the PRs in order. When the order changes, say so in chat and renumber every mention in the doc. Record the reason only if it was a real decision (in Decided), and fold it into what's already recorded about order then and there, so no stale fragments from earlier orders remain.
- Record every dependency between PRs or branches, including any base other than the default branch: why it exists and exactly what it uses (files, functions, commits), specific enough to recheck with one command. A dependency that only a later PR needs still counts.
- Before changing an order or base, recheck the recorded reason. When the reason changes or goes away, record that, then update the order or base.
- Refer to PRs by number and branch, never by `gh stack`'s stack ID, which Zach can't open.

## Related docs

Keep living docs related but independent: each should be enough on its own for its own work. Name a sibling doc for context instead of mirroring its content, and update a sibling only when the change actually concerns it. Some overlap is inevitable; keeping it small saves the cost of maintaining several docs at once.

## Starting and finishing

- Create a doc only after Zach says yes.
- When picking a doc up, check its working state against git and gh before acting on it: branches move and bases get rewritten.
- Near the end of the work, offer to distill what was learned into project-agnostic notes elsewhere in the notes repo; the living doc keeps its content. Before drafting, propose a short list of candidates and let Zach pick. A note earns its place when it would change how he does things later, is useful to remember, or is an interesting gotcha; something he already knew can qualify if it came up in a memorable or painful way. How much detail a note gets depends on how valuable the point is and how often it's likely to come up. Write each as the conclusion and its evidence, with numbers where they exist, not the story of how we got there, and keep tool knowledge to what a tool does and doesn't do, not a tutorial.
- For work, once settled, move what the team needs into the repo's `docs/`, and ask Zach what to keep in his notes and where.
