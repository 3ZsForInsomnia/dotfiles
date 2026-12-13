---
name: meetings
description: "Prepare for a work meeting, stay available during it, and process the notes afterwards. Prep gathers what's relevant from the notes repo, Jira, Confluence, and GitHub into a briefing in chat and creates the meeting note. Processing asks about gaps, reorganizes the notes into the meeting note, triages follow-ups and action items, and proposes updates to other notes. Use when the user says 'prep me for my meeting', 'meeting prep', 'I have a meeting with X', 'process my meeting', 'clean up my meeting notes', or comes back to a prep chat after the meeting."
user-invocable: true
---

# Meetings

One skill for a work meeting's whole life: prep before it, quick answers during it, processing after it. Usually all three happen in one chat, but each phase also works on its own: processing can start in a fresh chat days later, with no prep behind it.

## Principles

- **Prep lives in chat.** The briefing is for the user's head right before the meeting. Nothing generated goes into a note before the meeting except what the user picks in chat.
- **The notes are the user's.** Reorganize, don't rewrite: keep their wording and their personal asides. Add only what they approve.
- **Ask, don't guess.** An unclear fragment, an unknown owner, or a possible decision that may have only been floated becomes a question, never an assumption.
- **Existing notes change only by proposal.** Creating the meeting note needs no approval. Any change to a note that already exists is proposed first, with proposals batched.
- **Daily notes are never trimmed.** Meeting content written in a daily note stays there and is copied into the meeting note.
- **Link only where it adds something.** Use an inline link where it reads naturally and a footnote where it's a citation. Links don't need to go both ways.
- **Anything going to other people is shown first.** Every message is drafted in chat and sent only after the user OKs the exact text.
- **No PHI or member data** in notes, even if a transcript contains it.

## Where things live

All paths are relative to the notes repo (`~/Documents/sync`), an Obsidian vault edited as plain markdown. Callouts, footnotes, and `[[wikilinks]]` all work.

- **Meeting notes:** `1 - Work/13 - Meetings/13.NN - <Person, team, or project>/`. One folder per person, team, or project. A new one takes the next free `13.NN` number; propose the name before creating it. Files are `YYYY-MM-DD.md`, or `YYYY-MM-DD - <meeting name>.md` when the name adds something (a design review, yes; a 1:1, no).
- **Daily notes:** `9 - Resources/94 - Old activity notes/<YYYY>/<YYYY-Qn>/<YYYY-MM>/<YYYY-Www>/<YYYY-MM-DD-Weekday>.md`. Derive the year, quarter, month, ISO week, and weekday from the date. Meeting notes in them are usually loose bullets with no header, sitting next to unrelated personal entries.
- **Project notes:** `1 - Work/10 - Projects/<project>/`.
- **Living docs:** `planning-doc-*.md`, anywhere in the repo.
- **Technical notes:** `2 - Tech/`. Notes on specific libraries, packages, tools, vendors, and techniques (e.g. `22 - Tooling`, `20 - Frontend`).
- **Product docs:** `1 - Work/14 - Product/`. Product areas, domain concepts, and external systems the product works with.
- **Process notes:** `1 - Work/15 - Processes/`.
- **The meeting note template:** `9 - Resources/90 - Templates/Meeting Notes.md`. Its `{{VALUE:...}}` and `<% tp... %>` placeholders are Obsidian plugin syntax, so fill them in by hand. Leave `tags` out.
- **Cassidy transcripts:** the private Slack channel `zach-meeting-transcripts`. Cassidy posts one message per meeting, named after the meeting, with the transcript attached as a file. Match it by name and post time.
- **The schedule:** today's calendar events in Sunsama, which the user keeps current by hand.
- **Jira and Confluence:** the Atlassian MCP server or the `acli` CLI, whichever is available.
- **GitHub:** the `gh` CLI. Work repos are under `~/src/work`, mostly `platform`.

## Follow-ups and action items

Both go under the note's `## Follow ups` heading, the user's items first.

- **Follow-up:** something quick that needs no planning: a conversation to have, a check-in, a question to ask, a file to send, a manual workflow to kick off.
- **Action item:** real work that takes time and is worth tracking: a change to build, a doc to write, an investigation.

Items the user owns are checkboxes. Items other people own are plain bullets naming the owner, recorded but not tracked. When the owner is unclear, ask in the gap questions; if it's still unclear, it's the user's.

An item counts when someone committed to it or asked for it in the meeting, or when the user says it's one of theirs. A logical next step that nobody said out loud stays in the notes as discussion. The note is a record of the meeting, not an action plan.

## Prep

Run 10-30 minutes before the meeting. Aim for a whole prep, reading included, that fits in 10 minutes. It's a warm-up, not a project: the slower tier follows the tickets and PRs the notes point to instead of searching broadly.

1. **Identify the meeting.** Use what the user said, or the next event in Sunsama. If the purpose or what the user wants out of it isn't clear from the event and past notes, ask once.
2. **Gather, quick tier first.**
   - **Quick (local files, plus one Sunsama lookup):** past meeting notes with these people, team, or project; recent daily notes that mention them; related project notes, living docs, technical notes, and product docs; open (unchecked) follow-ups and action items involving the attendees or the topic, from any meeting note.
   - **Slower (several calls to external services):** Jira tickets and Confluence pages referenced in those notes or matching the topic; the user's recent PRs and commits on the topic.
   - **Slack:** only when the user asks.
   - **In a rush:** when the user says time is short, do the quick tier, give the briefing, then offer the slower tier.
3. **Brief in chat.** Shape it to the meeting: a 1:1, a design review, and a status sync need different things. Draw on: what the meeting is about, what happened in past meetings, open follow-ups and action items in both directions, relevant ticket and PR status, and what the user has done on the topic recently. Link the sources so the user can jump to them. Keep it short enough to read before the meeting starts. Say what you looked for and couldn't find.
4. **Create the meeting note.** Use the template, with the date (`MM-DD-YYYY` in frontmatter), attendees, and length from Sunsama or the user. Fill the owner fields only from what the user said; leave `feelings` empty. Put agenda items in only if the user picks them in chat. If the folder is new, propose it first.

## During the meeting

The chat stays open. Answer quick questions briefly, from what prep gathered or a fast lookup. If the user asks to add something to the meeting note, add it.

## Processing

Works in the prep chat or a fresh one.

1. **Gather.** Read the meeting note, if one exists, and the meeting's content in the daily note: the one the user names, or today's. Confirm which lines belong to the meeting when that's unclear. Read the Cassidy transcript, plus prep context if this is the prep chat.
2. **Ask gap questions in one batch, then wait.** Cover: fragments whose meaning is unclear; whether something was decided or only floated; who owns each follow-up and action item; and what the transcript shows that the notes don't (a decision, a commitment, something the user said they'd do). Transcript speaker labels can be wrong: don't attribute something to a person on the label alone. Nothing from the transcript goes into the note without the user's yes.
3. **Write the meeting note.** Create it if prep didn't. Group the content by topic, in the user's words, under the template's sections (Agenda, Notes, Decisions, Follow ups). Add context from linked tickets, PRs, or notes only where it makes the note easier to understand later. Copy from the daily note; never remove anything from it.
4. **Triage the user's items.** For each follow-up or action item the user owns, propose one of the following, one line each, and let the user approve or redirect:
   - **Do it now.** Something you can do in this chat, like sending a message or a file, or kicking off a workflow. Always ask first, and when it isn't obvious what you'll do, say exactly what you'll do. Show any message's exact text before sending.
   - **Put it somewhere.** A Sunsama task (`create_task`), a Jira ticket, or a note. For milestone-sized work, suggest the `milestone-authoring` skill or a milestone task in Sunsama: a task in the `W/Milestones` backlog folder with a `PREFIX-n` key, whose related tasks are titled `[PREFIX-n]: task name`.
   - **Just record it.** It stays in the note.
5. **Propose updates to other notes.** This covers decisions or context that belong in a project note, a living doc, a technical note, product docs, or a process note, plus a link from the daily note to the new meeting note when that helps. Batch the proposals and apply only the approved ones.
