#!/usr/bin/env python3
"""Parse zsh config files into zh's cache.

For each source file, writes <cache>/<path relative to root>.tsv: one line per
function or alias, with the fields in ENTRY_FIELDS. Names starting with `_` are
helpers and skipped.

Descriptions come from the comment block directly above a definition; a blank
line ends the block. Each comment line's role depends on how it starts:

    # Delete local branches whose remote is gone.   <- description
    #                                               <- paragraph break
    # $1: [Optional] Remote, default origin         <- argument
    # --dry-run: Show what would be deleted         <- flag
    #   and delete nothing                          <- continues the line above

Tags come from the file's path below the top folder: commands/git/prune.zsh is
tagged `git` and `prune`.
"""

import argparse
import re
import shlex
from dataclasses import dataclass
from pathlib import Path

ENTRY_FIELDS = ("kind", "name", "tags", "file", "line", "description", "args", "flags", "expansion")

ALIAS_DEFINITION = re.compile(r"^\s*alias\s+(?P<global>-g\s+)?(?P<name>[^\s=]+)=(?P<value>.*)$")
FUNCTION_DEFINITION = re.compile(
    r"^\s*(?:function\s+(?P<keyword_name>[^\s(){}]+)|(?P<paren_name>[^\s(){}=#$'\"]+)\s*\(\))"
)
COMMENT_LINE = re.compile(r"^\s*#(?!!)(?P<text>.*)$")


@dataclass(frozen=True)
class Definition:
    kind: str
    name: str
    line: int
    expansion: str = ""


@dataclass(frozen=True)
class Comment:
    description: tuple[str, ...]
    args: tuple[str, ...]
    flags: tuple[str, ...]


def alias_expansion(raw_value: str) -> str:
    try:
        words = shlex.split(raw_value, comments=True)
    except ValueError:
        return raw_value.strip()

    return words[0] if words else ""


def parse_definition(text: str, line_number: int) -> Definition | None:
    alias = ALIAS_DEFINITION.match(text)
    if alias:
        kind = "alias-g" if alias["global"] else "alias"
        return Definition(kind, alias["name"], line_number, alias_expansion(alias["value"]))

    function = FUNCTION_DEFINITION.match(text)
    if function:
        return Definition("func", function["keyword_name"] or function["paren_name"], line_number)

    return None


def is_listed(definition: Definition) -> bool:
    is_helper = definition.name.startswith("_")
    is_generated = "$" in definition.name

    return not (is_helper or is_generated)


def without_outer_blank_lines(lines: list[str]) -> tuple[str, ...]:
    start = next((i for i, line in enumerate(lines) if line), len(lines))
    end = len(lines) - next((i for i, line in enumerate(reversed(lines)) if line), len(lines))

    return tuple(lines[start:end])


def parse_comment(block: list[str]) -> Comment:
    description: list[str] = []
    args: list[str] = []
    flags: list[str] = []
    current = description

    for raw in block:
        text = raw[1:] if raw.startswith(" ") else raw
        stripped = text.strip()
        is_indented = text[:1].isspace()
        continues_previous = bool(is_indented and stripped and current is not description and current)

        if continues_previous:
            current[-1] = f"{current[-1]} {stripped}"
            continue

        current = args if stripped.startswith("$") else flags if stripped.startswith("-") else description
        current.append(stripped)

    return Comment(without_outer_blank_lines(description), tuple(args), tuple(flags))


def parse_entries(source_lines: list[str]):
    comment_block: list[str] = []

    for line_number, text in enumerate(source_lines, start=1):
        comment = COMMENT_LINE.match(text)
        if comment:
            comment_block.append(comment["text"])
            continue

        definition = parse_definition(text, line_number)
        if definition and is_listed(definition):
            yield definition, parse_comment(comment_block)

        comment_block = []


def tags_for(relative_path: Path) -> list[str]:
    parts = [*relative_path.parent.parts[1:], relative_path.stem]

    return [part.lower() for part in parts]


def encode(text: str) -> str:
    return text.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n")


def entry_row(definition: Definition, comment: Comment, tags: list[str], relative_path: Path) -> str:
    fields = (
        definition.kind,
        definition.name,
        " ".join(tags),
        str(relative_path),
        str(definition.line),
        "\n".join(comment.description),
        "\n".join(comment.args),
        "\n".join(comment.flags),
        definition.expansion,
    )

    return "\t".join(encode(field) for field in fields)


def write_cache_file(root: Path, cache_dir: Path, source: Path) -> None:
    relative_path = source.relative_to(root)
    tags = tags_for(relative_path)
    source_lines = source.read_text(errors="replace").splitlines()
    rows = [entry_row(definition, comment, tags, relative_path) for definition, comment in parse_entries(source_lines)]

    cache_file = cache_dir / f"{relative_path}.tsv"
    cache_file.parent.mkdir(parents=True, exist_ok=True)
    cache_file.write_text("".join(f"{row}\n" for row in rows))


def main() -> None:
    parser = argparse.ArgumentParser(description="Parse zsh config files into zh's cache.")
    parser.add_argument("--root", type=Path, required=True, help="the zsh config dir; paths and tags are relative to it")
    parser.add_argument("--cache", type=Path, required=True, help="the cache dir to write TSV files into")
    parser.add_argument("sources", type=Path, nargs="+", help="source files to (re)parse")
    options = parser.parse_args()

    for source in options.sources:
        write_cache_file(options.root, options.cache, source)


if __name__ == "__main__":
    main()
