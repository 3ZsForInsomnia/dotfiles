---
name: zsh-config
description: "How Zach's zsh config is organized and how to change it safely: where a new alias, function, completion, preview, or helper goes, how files and completions are named, the comment format zh reads, how files load, and the checks to run after any change (including the stale completion dump and work files that must stay out of the public repo). Use whenever adding, changing, moving, renaming, or deleting anything in the zsh config (`~/src/dotfiles/zsh`)."
user-invocable: true
---

# Zsh config

Zach's zsh config lives in his dotfiles repo, which is public on GitHub. Keep it organized the same way everywhere: the structure only stays useful if every change follows it.

## Layout

The config is the `zsh` stow package. Edit files in the repo; the shell runs them from where stow links them.

- Repo: `~/src/dotfiles/zsh/src/zsh/` (plus `zsh/.zshrc`, `zsh/.zshenv`, `zsh/.zprofile`).
- Runtime: `~/src/zsh/`, which is `$ZSH_CONFIG_DIR` (set in `.zshenv`). Every file there is a symlink into the repo.
- `commands/`: the commands Zach types, aliases and functions both, one file per topic (`docker.zsh`, `git/rebase.zsh`). Subfolders group a topic (`git/`, `kubernetes/`, `devenv/`, `work/`). A "commands file" is any `.zsh` file in it.
- `completions/`: zsh completion files, mirroring `commands/`'s folders.
- `previews/`: standalone scripts fzf runs to draw its preview pane; `previews/README.md` lists them.
- `tools/`: infrastructure, not commands: lazy loading, compilation, zh, you-should-use, fzf helpers.
- `utils` folders: helpers (see "Where a new thing goes").
- Root: `source-things.zsh` (loads everything), `plugins.zsh`, `path-modifiers.zsh`, `language-environments.zsh`, `p10k-segments.zsh`.

## Where a new thing goes

- **A command** (something Zach types) goes in the commands file for its topic, or a new one. File names are full words (`kubernetes.zsh`, never `kube.zsh` or `k8s.zsh`); command names inside can be as short as he likes (`k`, `kpf`).
- **A helper** (a function nothing types directly) lives at the narrowest scope that covers everything using it:
  1. Used by one file: stays in that file, named with a leading `_` (`_gprune_debug_log`).
  2. Used by 2+ files of one kind: that kind's `utils` folder (`commands/utils/arguments.zsh`, `completions/utils/`, `previews/utils/common.zsh`).
  3. Used by 2+ kinds (say a command and a completion): the top-level `utils/` folder.
  When a helper gains a user outside its scope, move it up a tier. Files in a `utils` folder are named by topic (`completions/utils/docker.zsh`, no `-utils` suffix).
- **Top-level `utils/` must work in a bare `zsh -c`**, because previews run that way and anything there may end up called from one. A bare shell has what `.zshenv` sets (`ZSH_CONFIG_DIR`, the `XDG_*` variables) and nothing from `.zshrc` or the files it loads: no aliases (interactive `grep` is `rg -i` and `find` is `fd -H`), no command functions, no variables like `W_PATH` (`path-modifiers.zsh`) or `GIT_MAIN_BRANCH` (`.env`). So a top-level util calls real commands by name, sources other utils it needs (`source "$ZSH_CONFIG_DIR/utils/git.zsh"`), and takes anything shell-specific as a parameter.
- **Caching a slow command's output:** use `cache_get [-b] <key> <ttl-seconds> <command...>` and `cache_invalidate <key pattern>` from `utils/cache.zsh` rather than a new cache. `-b` serves the cached output even when it's older than the TTL and refreshes it in the background, so only the very first call waits; git branch and tag completion use it with a TTL of 0 (always refresh behind). Entries are plain files directly in `~/.cache/zsh/`; failed commands aren't cached. `completions/utils/_kubernetes-cache` is the example.
- **Work-only things** go in `commands/work/` and `completions/work/`. Nothing else may have "work" in its path: `.gitignore` has `*work*` to keep work files out of the public repo, and it matches any path containing the word. Name around it (`git/wtrees.zsh` for worktrees) rather than adding `.gitignore` exceptions.

## Naming

- **Completions:** one completion file per commands file, at `completions/<same folder>/_<path>`, where `<path>` is the commands file's path under `commands/` without `.zsh`, with `/` turned into `-`. `commands/git/rebase.zsh` → `completions/git/_git-rebase`; `commands/misc.zsh` → `completions/_misc`; `commands/work/kubernetes.zsh` → `completions/work/_work-kubernetes`. The file name is the name of the function zsh calls, and zsh has one global namespace for those, which is why the path is flattened into the name.
- **Completions for a command with no commands file** (a script in `personal-scripts`, a plugin's command) are named after the command, at the top of `completions/`: `_dates`, `_jump`, `_zh`.
- **Never reuse a completion name zsh or a tool already ships.** Ours would silently replace theirs everywhere (`_files` completes file paths for every command). Check in an interactive login shell: `zsh -ilc 'print -l ${^fpath}/_name(N)'`; any result outside `$ZSH_CONFIG_DIR/completions` means the name is taken, so rename the commands file. `completions/_docker` is a vendored copy of docker's own completion: leave it unedited.
- **Previews:** `previews/<topic>-<thing>.zsh` (`git-commit.zsh`, `kubernetes-pod.zsh`).
- A leading `_` on a function means private to its file or to completion; zh doesn't list those.

## The comment format zh reads

`zh` (and `zhf`) list commands by tag; tags come from the file's path (`commands/git/prune.zsh` is tagged `git` and `prune`). Descriptions come from the comment block directly above each definition. Every new or changed command gets one.

- The block is the `#` lines directly above `function x`, `x()`, `alias x=`, or `alias -g X=`, with no blank line between. A blank line ends it, so a section header must have a blank line under it or it becomes the next definition's description.
- A line's role depends on how it starts: `$` is an argument (`$1:`, `$2:`, `$@:`), `-` is a flag (`--dry-run:`), anything else is description. A lone `#` separates paragraphs. A line indented after the `#` continues the argument or flag above it.
- Functions list their arguments and flags. Aliases get a description only: whatever follows an alias lands wherever its expansion takes it, so describe the usual input in words ("Takes the commit message").
- Two or three lines of description is the convention, not a rule. Detail beyond that belongs in a function's `-h`.
- No trailing comments on alias lines; one format everywhere.

```zsh
# Delete the local branch for one PR, whatever its state.
# Shows the PR's title, author, and state, then asks first.
#
# $1: PR number
function gprunepr() {
```

zh skips `index.zsh` files, anything in a `utils` folder, and `_`-prefixed names, and re-parses changed files on its next call.

## Completions

- **One completion file per commands file,** covering that file's functions. When a function is added, renamed, or removed, or its arguments change, update the completion in the same change. Commands and completions should never be out of sync.
- **List functions only on the `#compdef` line, never aliases.** `COMPLETE_ALIASES` is off (and stays off), so zsh replaces an alias with its expansion before completing: `k <tab>` gets kubectl's own completion. An alias name on a `#compdef` line is never used. If an alias needs completion of its own, make it a function.
- **Shape of a completion file:** first line `#compdef fn1 fn2 ...`; define `function _the-file-name() { ... }`, branch on `$service` (the command being completed) and `$CURRENT` (the word position), and call `_the-file-name "$@"` as the last line. Commands that take no arguments get a file whose body is `return 0`.
- **Never fall back to offering a list of command names** when nothing specific applies; complete nothing (or `_message` a hint) instead.
- **Shared completion helpers** are autoloadable files in `completions/utils/` (first line `#autoload`, named `_comp-<topic>`), or `.zsh` files the completions `source`. A file of functions must be `source`d, not `autoload`ed: `autoload -Uz path/_file` only registers a function named after the file, and the functions inside never get defined. Guard the source: `(( $+functions[_kube_comp_pods] )) || source "$ZSH_CONFIG_DIR/completions/utils/_kubernetes-cache"`.
- `.zshrc` puts `completions/` and every folder under it on `fpath`, so a new subfolder needs no setup.

## Loading

- `commands/index.zsh` loads the top-level commands files three ways: eagerly (its `sources=(...)` list), on entering a directory (`lazyLoad directory <dir> <file>`: `~/src`, the notes repo, or `$W_PATH`, the work repos), or after the first prompt (`zsh-defer source`). A new top-level commands file needs a line there in whichever way fits; things only needed for work go under `$W_PATH`.
- Each subfolder's `index.zsh` sources every `.zsh` file in its folder by glob, so a new file in a subfolder needs no index change. `kubernetes/index.zsh` relies on `core.zsh` sorting first.
- Don't `setopt local_options` in a sourced file: it only works inside a function, so at a file's top level it changes the option for the whole shell.

## Work files and secrets

Work files are gitignored (by `*work*`) and backed up to Zach's private `secrets` repo with `mksecret`. `mksecret -h` is the source of truth for how it works; the steps that come up in zsh work:

- **New work file:** `mksecret add <path>`. A dotfiles commit runs `mksecret sync` (a post-commit hook), which copies tracked secrets into the secrets repo and pushes it.
- **Renaming or moving an ignored file:** `git mv` fails on it, so use `mv`, then `mksecret add` the new path, then `git -C ~/src/secrets rm <old path relative to the secrets repo>`. `mksecret check` lists anything tracked whose source is gone.
- **Before every commit:** `git diff --cached --name-only | grep -i work` must print nothing except intentional, non-work matches. A rename can move a file into or out of the ignore rule.
- **Ignore rules can also swallow a moved file silently.** Besides the repo's `.gitignore`, Zach's global one (`~/.config/git/.gitignore_global`) ignores `tags.*` (ctags output), which matches `commands/git/tags.zsh`. A tracked file keeps being tracked through `git mv`, but after a plain `mv` plus `git add -A` it's left out. When a move involves `mv`, compare `git diff --cached --stat`: deletions far above insertions mean a file didn't come across; `git check-ignore -v <path>` says which rule, and `git add -f` re-adds it.

## After any change

1. `zsh -n <file>` on every file touched (syntax only).
2. **Relink:** from `~/src/dotfiles`, `stow --no-folding --target=$HOME --ignore='\.zwc$' zsh` (Zach's `unstow zsh` alias; aliases aren't available in a non-interactive tool shell, so run the command itself). Then remove what moved or deleted files left behind: dangling links (`find ~/src/zsh -type l ! -exec test -e {} \; -delete`) and compiled `.zwc` files whose source is gone, in both `~/src/zsh` and the repo. A dangling link named like a completion (`_ls`) silently hides zsh's own completion of that name.
3. **If any completion changed: delete the completion dump** (`rm -f ~/.cache/zsh/compdump ~/.cache/zsh/compdump.zwc`, or Zach's `reload-completions` alias). `.zshrc` runs `compinit -C`, which loads the dump without checking it against the files, so without this, shells keep using the old completion map and error on deleted files (`function definition file not found`). Shells already open need `reload-completions` or `exec zsh`.
4. **Test in a real new shell:** `zsh -ilc '<command>'` (login, so Homebrew's completions are on `fpath`). For completions, check what the rebuilt dump maps a command to: `grep -o "'cmd' '[^']*'" ~/.cache/zsh/compdump`.
5. **For renames or moves of completions, diff the completion map** before and after. Snapshot with a fresh scan: `zsh -ilc 'unset _comps; autoload -Uz compinit; compinit -D -u; for k v in "${(@kv)_comps}"; do print -r -- "$k $v"; done | sort' > before.txt`, the same into `after.txt`, then `diff`. The only differences should be the ones intended; a command switching to a different completion file usually means two files claim it.
6. **Testing completion logic:** a `zpty`-driven shell doesn't trigger completion in this environment. Instead, stub zsh's helpers (`_describe() { ... }`, `_message() { ... }` printing their arguments), set `service`, `CURRENT`, and `words` as if the command line had been typed, and `source` the completion file.
7. **Before a big change** (many moves or deletions), tag the current commit (`git tag <name>`) and tar the zsh tree including ignored files (`tar -czf ~/<name>.tar.gz --exclude='*.zwc' zsh` from `~/src/dotfiles`): git can't restore ignored files. Commit each logical step separately.
