#!/usr/bin/env node
// Interactive git-worktree pruner. Requires `gh` (authenticated) and `git`.
// Groups the current repo's worktrees by how safe they are to remove, then removes
// the ones you select.
//
// Flags: --stale-days N (default 14); --dry-run (plan only); -h/--help (usage).

import { execFile } from 'node:child_process'
import { promisify } from 'node:util'

import { checkbox, confirm, Separator } from '@inquirer/prompts'

const run = promisify(execFile)

const MS_PER_DAY = 86_400_000
const DEFAULT_STALE_DAYS = 14
const BRANCH_COL_WIDTH = 48

async function main() {
  if (process.argv.includes('-h') || process.argv.includes('--help')) {
    printHelp()
    return
  }

  const staleDays = parseStaleDays(process.argv)
  const dryRun = process.argv.includes('--dry-run')

  await requireGh()

  const { primaryPath, worktrees } = await gatherWorktrees()

  if (worktrees.length === 0) {
    console.log('No removable worktrees found.')
    return
  }

  console.log(`Inspecting ${worktrees.length} worktree(s)...`)

  const enriched = await Promise.all(worktrees.map(enrich))

  reportPrErrors(enriched)

  const grouped = categorize(enriched, staleDays)

  console.log(
    `Found: ${grouped.merged.length} merged (safe), ` +
      `${grouped.staleUnclear.length} unclear/stale, ` +
      `${grouped.active.length} active.\n`,
  )

  if (dryRun) {
    printPlan(grouped, staleDays)
    return
  }

  const selected = await promptSelection(grouped, staleDays)

  if (selected.length === 0) {
    console.log('Nothing selected. Exiting.')
    return
  }

  const removed = await removeWorktrees(selected, primaryPath)

  await maybeDeleteMergedBranches(removed, primaryPath)

  if (removed.length > 0) {
    await run('git', ['worktree', 'prune'], { cwd: primaryPath })
  }
}

function printHelp() {
  const name = process.argv[1]?.split('/').pop() ?? 'prune-worktrees.mjs'

  console.log(`prune-worktrees — interactive git-worktree pruner

Usage:
  node ${name} [options]

Options:
  --stale-days N   Age threshold (days) for the stale/active split (default: 14).
  --dry-run        Print the grouped removal plan and exit. No prompts, no changes.
  -h, --help       Show this help and exit.

Requires git and an authenticated \`gh\`; exits non-zero if gh is unavailable.

Groups the repo's worktrees (excluding the primary one) by how safe they are to
remove, then lets you multi-select which to delete:

  Merged   PR merged, HEAD still at the merged commit, tree clean. Pre-selected.
  Unclear  unmerged / ahead of merged / dirty / no PR, older than --stale-days.
  Active   last commit within --stale-days.

Removal uses \`git worktree remove --force\` (required for worktrees containing
submodules). Dirty worktrees are never pre-selected and require an explicit
force-confirm. After removing merged worktrees, optionally deletes their branches.`)
}

function parseStaleDays(argv) {
  const flag = argv.find((arg) => arg.startsWith('--stale-days'))

  if (!flag) {
    return DEFAULT_STALE_DAYS
  }

  const inline = flag.includes('=') ? flag.split('=')[1] : argv[argv.indexOf(flag) + 1]
  const parsed = Number.parseInt(inline, 10)

  return Number.isFinite(parsed) && parsed > 0 ? parsed : DEFAULT_STALE_DAYS
}

async function requireGh() {
  try {
    await run('gh', ['auth', 'status'])
  } catch {
    console.error('`gh` is required and must be authenticated (run `gh auth login`). Aborting.')
    process.exit(1)
  }
}

async function gatherWorktrees() {
  const { stdout } = await run('git', ['worktree', 'list', '--porcelain'])

  const [primary, ...rest] = stdout.trim().split('\n\n').map(parseWorktreeBlock)

  // The primary working tree is never a removal candidate, and it stays a valid cwd for
  // destructive git commands even when the worktree we launched from gets removed.
  return {
    primaryPath: primary.path,
    worktrees: rest.filter((record) => record.path && !record.bare),
  }
}

function parseWorktreeBlock(block) {
  const lines = block.split('\n')
  const field = (prefix) => lines.find((line) => line.startsWith(prefix))?.slice(prefix.length)

  return {
    path: field('worktree ') ?? '',
    head: field('HEAD ') ?? '',
    branch: field('branch refs/heads/') ?? null,
    detached: lines.includes('detached'),
    bare: lines.includes('bare'),
  }
}

async function enrich(worktree) {
  const [lastCommitISO, dirty, prResult] = await Promise.all([
    gitOut(worktree.path, ['log', '-1', '--format=%cI']),
    gitOut(worktree.path, ['status', '--porcelain']).then((out) => out !== ''),
    worktree.branch ? fetchPr(worktree.branch) : Promise.resolve({ pr: null, error: null }),
  ])

  const ageDays = (Date.now() - new Date(lastCommitISO).getTime()) / MS_PER_DAY

  return { ...worktree, ageDays, dirty, pr: prResult.pr, prError: prResult.error }
}

async function gitOut(cwd, args) {
  const { stdout } = await run('git', ['-C', cwd, ...args])

  return stdout.trim()
}

async function fetchPr(branch) {
  try {
    const { stdout } = await run('gh', [
      'pr', 'list', '--head', branch, '--state', 'all',
      '--json', 'number,state,mergedAt,headRefOid,url',
    ])

    const prs = JSON.parse(stdout)

    return { pr: prs.find((entry) => entry.state === 'MERGED') ?? prs[0] ?? null, error: null }
  } catch (error) {
    return { pr: null, error: error.stderr?.trim() || error.message }
  }
}

function reportPrErrors(enriched) {
  const failures = enriched.filter((worktree) => worktree.prError)

  if (failures.length === 0) {
    return
  }

  const lines = failures.map((worktree) => `  ${worktree.branch}: ${worktree.prError}`).join('\n')

  console.error(
    `\nWarning: could not resolve PR status for ${failures.length} branch(es) via gh:\n${lines}\n` +
      '  These show as "PR status UNKNOWN" and are never pre-selected.\n',
  )
}

// Provably safe: the branch's PR is merged AND the worktree still sits exactly on the
// commit that was merged AND nothing is uncommitted. The HEAD===headRefOid check matters
// because the repo squash-merges, so the branch never becomes an ancestor of main.
function isSafeMerged(worktree) {
  return (
    worktree.pr?.state === 'MERGED' &&
    worktree.pr.headRefOid === worktree.head &&
    !worktree.dirty
  )
}

function categorize(worktrees, staleDays) {
  const merged = worktrees.filter(isSafeMerged)
  const unclear = worktrees.filter((worktree) => !isSafeMerged(worktree))

  const byAgeDesc = (a, b) => b.ageDays - a.ageDays

  return {
    merged: merged.sort((a, b) => (a.branch ?? '').localeCompare(b.branch ?? '')),
    staleUnclear: unclear.filter((w) => w.ageDays > staleDays).sort(byAgeDesc),
    active: unclear.filter((w) => w.ageDays <= staleDays).sort(byAgeDesc),
  }
}

function describe(worktree) {
  const branch = worktree.branch ?? '(detached)'
  const age = `${Math.floor(worktree.ageDays)}d`.padStart(5)

  const pr = worktree.prError
    ? 'PR status UNKNOWN'
    : worktree.pr
      ? `PR #${worktree.pr.number} ${worktree.pr.state}`
      : 'no PR'

  const ahead =
    worktree.pr?.state === 'MERGED' && worktree.pr.headRefOid !== worktree.head
      ? ' · ahead of merged commit'
      : ''

  const dirty = worktree.dirty ? ' · uncommitted (needs force)' : ''

  return `${branch.padEnd(BRANCH_COL_WIDTH)}${age}  ${pr}${ahead}${dirty}`
}

function toGroups(grouped, staleDays) {
  return [
    { header: '── Merged — safe to remove ──', worktrees: grouped.merged, checked: true },
    { header: `── Unmerged / unclear · stale (>${staleDays}d) ──`, worktrees: grouped.staleUnclear, checked: false },
    { header: `── Active (≤${staleDays}d) ──`, worktrees: grouped.active, checked: false },
  ]
}

function printPlan(grouped, staleDays) {
  const rendered = toGroups(grouped, staleDays)
    .filter((group) => group.worktrees.length > 0)
    .map((group) => {
      const tag = group.checked ? '  [pre-selected]' : ''
      const rows = group.worktrees.map((worktree) => `  ${describe(worktree)}`).join('\n')

      return `${group.header}${tag}\n${rows}`
    })
    .join('\n\n')

  console.log(`Dry run — no changes will be made.\n\n${rendered}`)
}

async function promptSelection(grouped, staleDays) {
  const choices = toGroups(grouped, staleDays)
    .filter((group) => group.worktrees.length > 0)
    .flatMap((group) => [
      new Separator(group.header),
      ...group.worktrees.map((worktree) => ({
        name: describe(worktree),
        value: worktree,
        checked: group.checked,
      })),
    ])

  return checkbox({
    message: 'Select worktrees to remove (space toggles, enter confirms):',
    choices,
    pageSize: 25,
    loop: false,
  })
}

async function removeWorktrees(selected, primaryPath) {
  const { toRemove: approved, skipped } = await resolveRemovable(selected)

  if (skipped.length > 0) {
    const names = skipped.map((worktree) => worktree.branch ?? worktree.path).join(', ')
    console.log(`Skipping ${skipped.length} dirty worktree(s) (force declined): ${names}`)
  }

  const toRemove = await dropNewlyDirty(approved)

  if (toRemove.length === 0) {
    console.log('Nothing to remove.')
    return []
  }

  const plan = toRemove
    .map((worktree) => `  ${(worktree.branch ?? '(detached)').padEnd(BRANCH_COL_WIDTH)}${worktree.path}`)
    .join('\n')

  console.log(`\nWill remove ${toRemove.length} worktree(s):\n${plan}\n`)

  const proceed = await confirm({ message: 'Proceed?', default: true })

  if (!proceed) {
    console.log('Aborted; nothing removed.')
    return []
  }

  const outcomes = await toRemove.reduce(
    async (acc, worktree) => [...(await acc), await removeOne(worktree, primaryPath)],
    Promise.resolve([]),
  )

  const removed = outcomes.filter(Boolean)
  const failed = toRemove.length - removed.length

  console.log(`\nRemoved ${removed.length} worktree(s).${failed > 0 ? ` ${failed} failed — see errors above.` : ''}`)

  return removed
}

async function resolveRemovable(selected) {
  const dirty = selected.filter((worktree) => worktree.dirty)

  if (dirty.length === 0) {
    return { toRemove: selected, skipped: [] }
  }

  const force = await confirm({
    message: `${dirty.length} selected worktree(s) have uncommitted changes. Force-remove and discard those changes?`,
    default: false,
  })

  if (force) {
    return { toRemove: selected, skipped: [] }
  }

  return { toRemove: selected.filter((worktree) => !worktree.dirty), skipped: dirty }
}

async function dropNewlyDirty(worktrees) {
  const checks = await Promise.all(
    worktrees.map(async (worktree) => {
      // Snapshot-dirty worktrees were already force-approved above; only re-check the ones
      // that were clean when scanned, in case they changed while the prompts were open.
      if (worktree.dirty) {
        return { worktree, becameDirty: false }
      }

      const status = await gitOut(worktree.path, ['status', '--porcelain'])

      return { worktree, becameDirty: status !== '' }
    }),
  )

  const becameDirty = checks.filter((check) => check.becameDirty).map((check) => check.worktree)

  if (becameDirty.length > 0) {
    const names = becameDirty.map((worktree) => worktree.branch ?? worktree.path).join(', ')
    console.log(`Skipping ${becameDirty.length} worktree(s) that became dirty since scanning: ${names}`)
  }

  return checks.filter((check) => !check.becameDirty).map((check) => check.worktree)
}

async function removeOne(worktree, primaryPath) {
  // `--force` is required to remove a worktree that contains an initialized submodule,
  // even when it is otherwise clean. Uncommitted work is guarded separately by the
  // force-confirm in resolveRemovable, so reaching here means removal is intended. Runs
  // from the primary worktree so removing the launch directory can't break the loop.
  const args = ['worktree', 'remove', '--force', worktree.path]

  try {
    await run('git', args, { cwd: primaryPath })
    console.log(`  removed ${worktree.path}`)
    return worktree
  } catch (error) {
    console.error(`  FAILED ${worktree.path}\n    ${error.stderr?.trim() || error.message}`)
    return null
  }
}

async function maybeDeleteMergedBranches(removed, primaryPath) {
  const mergedBranches = removed.filter((worktree) => isSafeMerged(worktree) && worktree.branch)

  if (mergedBranches.length === 0) {
    return
  }

  const deleteBranches = await confirm({
    message: `Also delete ${mergedBranches.length} merged branch(es)? Their work is already in main.`,
    default: false,
  })

  if (!deleteBranches) {
    return
  }

  await mergedBranches.reduce(
    async (acc, { branch }) => {
      await acc
      await deleteBranch(branch, primaryPath)
    },
    Promise.resolve(),
  )
}

async function deleteBranch(branch, primaryPath) {
  try {
    await run('git', ['branch', '-D', branch], { cwd: primaryPath })
    console.log(`  deleted branch ${branch}`)
  } catch (error) {
    console.error(`  FAILED branch ${branch}\n    ${error.stderr?.trim() || error.message}`)
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    if (error?.name === 'ExitPromptError') {
      process.exit(0) // user hit Ctrl-C
    }

    console.error(error)
    process.exit(1)
  })
