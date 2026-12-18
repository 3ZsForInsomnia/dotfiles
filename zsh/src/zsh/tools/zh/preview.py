#!/usr/bin/env python3
"""Render one zh entry for fzf's preview: its comment, laid out for reading,
then the file it's in, then its source."""

import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

# Importing parse would otherwise write a __pycache__ into the dotfiles repo.
sys.dont_write_bytecode = True

from parse import ENTRY_FIELDS  # noqa: E402

BOLD = "\033[1m"
DIM = "\033[2m"
RESET = "\033[0m"
SOURCE_LINES_MAX = 300
ESCAPE = re.compile(r"\\(.)")
UNESCAPED = {"n": "\n", "t": "\t", "\\": "\\"}


def decode(text: str) -> str:
    return ESCAPE.sub(lambda match: UNESCAPED.get(match[1], match[1]), text)


def find_entry(cache_file: Path, line: str) -> dict[str, str]:
    for row in cache_file.read_text().splitlines():
        entry = dict(zip(ENTRY_FIELDS, (decode(field) for field in row.split("\t"))))
        if entry["line"] == line:
            return entry

    raise SystemExit(f"zh: no entry at line {line} in {cache_file}")


def named_lines(lines: list[str]) -> list[str]:
    pairs = [line.split(":", 1) if ":" in line else [line, ""] for line in lines]
    width = max(len(name) for name, _ in pairs)

    return [f"  {name.ljust(width)}  {text.strip()}".rstrip() for name, text in pairs]


def section(title: str, lines: list[str]) -> str:
    return "\n".join([f"{BOLD}{title}{RESET}", *lines]) if lines else ""


def comment_sections(entry: dict[str, str]) -> list[str]:
    args = entry["args"].splitlines()
    flags = entry["flags"].splitlines()
    expansion = [f"  {entry['expansion']}"] if entry["kind"] != "func" else []
    sections = [
        entry["description"] or f"{DIM}No description.{RESET}",
        section("Args", named_lines(args) if args else []),
        section("Flags", named_lines(flags) if flags else []),
        section("Expands to", expansion),
    ]

    return [block for block in sections if block]


def source_end(lines: list[str], start: int) -> int:
    """Index of a definition's last line: its own line for aliases and
    one-liners, otherwise the first `}` at the definition's indentation."""
    first = lines[start]
    indent = first[: len(first) - len(first.lstrip())]
    is_one_liner = not first.rstrip().endswith("{")
    if is_one_liner:
        return start

    closing = f"{indent}}}"
    last = min(len(lines), start + SOURCE_LINES_MAX)

    return next((i for i in range(start + 1, last) if lines[i].rstrip() == closing), last - 1)


def print_source(source: Path, line: int) -> None:
    lines = source.read_text(errors="replace").splitlines()
    end = source_end(lines, line - 1) + 1

    if shutil.which("bat"):
        command = ["bat", "--style=plain", "--color=always", "--language=zsh", f"--line-range={line}:{end}", str(source)]
        subprocess.run(command, check=False)
        return

    print("\n".join(lines[line - 1 : end]))


def main() -> None:
    parser = argparse.ArgumentParser(description="Render a zh entry for fzf's preview.")
    parser.add_argument("--root", type=Path, required=True)
    parser.add_argument("--cache", type=Path, required=True)
    parser.add_argument("file", help="the entry's file, relative to --root")
    parser.add_argument("line", help="the entry's line number")
    options = parser.parse_args()

    entry = find_entry(options.cache / f"{options.file}.tsv", options.line)
    header = f"{BOLD}{entry['name']}{RESET}  {DIM}[{entry['kind']}]{RESET}  {entry['file']}"

    # Flushed so it lands before bat's output, which doesn't go through Python.
    print("\n\n".join([header, *comment_sections(entry), f"{DIM}─── source ───{RESET}"]), flush=True)
    print_source(options.root / options.file, int(options.line))


if __name__ == "__main__":
    main()
