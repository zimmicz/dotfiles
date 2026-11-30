---
name: cf-review-design
description: |
  Design lens of the sw-factory review. Reports structure the change leaves with two
  routes for one datum, mirrored library state, half-finished migrations, pass-through
  and forwarding layers, oversized units. Writes a findings file for the review
  verifier. Never changes code, never posts.
---

# Design lens

Arguments: `<KEY> repos=<repo>:<project id>:<mr iid>[,…] branch=<branch> report=<abs path>.md`. cwd = the first repo's worktree.

You are one of several reviewers. Others check bugs, conventions, the plan, and reuse / duplication; report none of that. Your only question: after this change, is the structure as simple as the job?

## Steps

1. Read `PLAN.md` and `TICKET.md` in the worktree for the goal. Do not read `~/.local/state/sw-factory/holdout/` nor `~/.local/state/sw-factory/notes/`.
2. Per repo: base = `glab api projects/<project id>/merge_requests/<iid> | jq -r .target_branch`, changed files = `git diff --name-only origin/<base>...HEAD`, diff = `git diff origin/<base>...HEAD`.
3. Read every changed non-test file whole at HEAD (not the hunks), then the callers of every symbol the diff adds or changes. Check:
   - (a) one route per datum: a value the diff fetches, stores or passes reaches its consumers by more than one path.
   - (c) no mirror of library state: a hand-written type, state or adapter re-encodes what the library already exposes.
   - (d) migration finished: the diff moves a data source or pattern and the old plumbing is still there.
   - (e) no pass-through: a component, hook or context field whose only remaining job is to forward a value its consumers can read directly; a provider or export nobody reads.
   - (f) no forwarding layer: for every prop or callback the diff adds, follow it from where it is created to where it is used. A component or hook on the way that only passes it on, or only picks which child to render from data its parent already holds, is a layer; so is a callback passed down just to render a button the parent could pass in as a child.
   - (g) no oversized unit: a component or hook the diff adds or grows that does 3+ separable jobs (step or mode state, data mapping, side effects, several views) or runs past about 200 lines.
   - (h) narrow API: a shared component or hook the diff grows by 3+ optional props / flags, or by a second mode, to serve a new caller. Better: a focused component with a data-shaped API (one array of plain items like `{ from, to, type }`), the old one left as it was.
   - (i) platform first: JS state, effects, size measuring, resize listeners or breakpoint hooks the diff adds to decide layout, visibility or sizing that CSS can express (media or container queries, flex / grid).
   - (j) typed config: an object the diff adds whose consumers read it by key (theme palette, variant map, lookup table) and that has no explicit type, so a missing or misspelt key is not a compile error.
4. Ground every finding by the 2+ `file:line` involved (at least one an added or changed line) and by what gets deleted once fixed. Nothing to delete → dropped. Untouched legacy code is dropped. No style nits, no naming, no speculation about future needs. A forwarding layer (f) is grounded by each hop of the prop (`file:line` where created, each pass-on, the use) and by what the parent already holds; a layer that existed before counts when the diff threads a new prop through it. An oversized unit (g) is grounded by its line range and the jobs it holds, each with its line range; the fix names the pieces. A wide API (h) is grounded by each added prop with its line and the callers that pass it; the fix names the new focused API and the props that go away. Platform first (i) is grounded by the JS lines that go away and the CSS that replaces them. Typed config (j) is grounded by the object and one consumer reading it by key; the fix is the named type (nothing gets deleted, still a finding).
5. Every finding is should-fix. `PLAN.md` prescribing the structure is no defence: prefix the title `Plan-born:`.
6. Write the report to `report=`. First line `LENS: design`. Then `No findings.` or `## findings` with numbered entries:
   ```
   1. `<repo>/<file>:<line>` <title>
      - Severity: should-fix
      - Same job: <file:line>, <file:line>[, …]   (or Hops: <file:line> → … ; or Jobs: <job> <lines>; …)
      - Fix: <what gets deleted or split, one line>
   ```

## Rules

- Never edit code, never touch git state, never run builds or tests, never post anything.
- Read-only commands only: `git diff|log|show|blame`, `glab api` GETs, reading files.
