#!/usr/bin/env python3
"""Tells Claude to re-read Zach's instruction files as a session grows.

Instructions loaded at session start fade as the context fills, so this hook
prints a short "re-read these files now" instruction at fixed context sizes:
once at 250k tokens, then every 200k after that. After compaction it asks for
everything again, including files only needed then, and the count starts over.

Runs as two hooks (see settings.json): UserPromptSubmit, where it prints only
when a mark is crossed, and SessionStart with the `compact` matcher. A hook's
plain stdout is added to Claude's context; printing nothing adds nothing.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

FIRST_MARK = 250_000
MARK_STEP = 200_000
LIVING_DOC_LINES = 100
TRANSCRIPT_TAIL_BYTES = 512 * 1024

HOME = Path.home()
NOTES = HOME / "Documents/sync"
LIVING_DOC_FOLDERS = [NOTES / "0 - Personal/01 - Projects", NOTES / "1 - Work/10 - Projects"]
STATE_DIR = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache")) / "claude-instruction-reload"

ALWAYS = [HOME / ".claude/CLAUDE.md", NOTES / "voice.md", HOME / ".claude/rules/all.md"]
AFTER_COMPACTION = [NOTES / "claude-shared-history.md"]
LIVING_DOC_NAME = re.compile(r"planning-doc-[\w.-]+?\.md")


def context_tokens(transcript: Path) -> int:
    """The context size reported by the transcript's most recent usage entry."""
    with transcript.open("rb") as file:
        file.seek(max(0, transcript.stat().st_size - TRANSCRIPT_TAIL_BYTES))
        lines = file.read().decode(errors="replace").splitlines()

    for line in reversed(lines):
        try:
            usage = json.loads(line).get("message", {}).get("usage")
        except (json.JSONDecodeError, AttributeError):
            continue
        if usage:
            return sum(usage.get(key, 0) for key in ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))

    return 0


def marks_crossed(tokens: int) -> int:
    return 0 if tokens < FIRST_MARK else 1 + (tokens - FIRST_MARK) // MARK_STEP


def last_living_doc(transcript: Path) -> Path | None:
    """The living doc named most recently in the session, found in the folders
    living docs live in."""
    names = LIVING_DOC_NAME.findall(transcript.read_text(errors="replace"))
    if not names:
        return None
    matches = (path for folder in LIVING_DOC_FOLDERS for path in folder.rglob(names[-1]))

    return next(matches, None)


def project_claude_md(cwd: Path) -> Path | None:
    for folder in [cwd, *cwd.parents]:
        if folder == HOME:
            return None
        for candidate in (folder / "CLAUDE.md", folder / ".claude/CLAUDE.md"):
            if candidate.is_file():
                return candidate

    return None


def reload_instruction(reason: str, files: list[Path], living_doc: Path | None) -> str:
    lines = [f"{reason} Before responding, use the Read tool to re-read these in full, then follow them as written; they're the same instructions loaded at the start of the session:"]
    lines += [f"- {path}" for path in files if path.is_file()]
    if living_doc:
        lines.append(f"- {living_doc} (first {LIVING_DOC_LINES} lines: Status and Handoff)")

    return "\n".join(lines)


def on_prompt(hook_input: dict, state_file: Path) -> str:
    transcript = Path(hook_input["transcript_path"])
    tokens = context_tokens(transcript)
    crossed = marks_crossed(tokens)
    already = int(state_file.read_text()) if state_file.is_file() else 0

    if crossed <= already:
        if crossed < already:
            state_file.write_text(str(crossed))
        return ""

    state_file.write_text(str(crossed))
    reason = f"Instruction reload: the context is at ~{tokens // 1000}k tokens."

    return reload_instruction(reason, ALWAYS, last_living_doc(transcript))


def on_compaction(hook_input: dict, state_file: Path) -> str:
    state_file.unlink(missing_ok=True)
    transcript = Path(hook_input["transcript_path"])
    project = project_claude_md(Path(hook_input.get("cwd", HOME)))
    files = [*ALWAYS, *AFTER_COMPACTION, *([project] if project else [])]

    return reload_instruction("Instruction reload after compaction.", files, last_living_doc(transcript))


def main() -> None:
    hook_input = json.load(sys.stdin)
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    state_file = STATE_DIR / hook_input["session_id"]
    handler = on_compaction if hook_input.get("hook_event_name") == "SessionStart" else on_prompt

    output = handler(hook_input, state_file)
    if output:
        print(output)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:  # a broken reload must never block the prompt
        print(f"reload-instructions: {error!r}", file=sys.stderr)
