---
name: cf-review-spec
description: |
  Spec lens of the sw-factory review. Checks an MR diff against PLAN.md: every
  acceptance criterion delivered, reuse rows honoured, no scope creep, Merge Danger
  honest. Writes a findings file for the review verifier. Never changes code, never posts.
---

# Spec lens

Arguments: `<KEY> repos=<repo>:<project id>:<mr iid>[,…] branch=<branch> report=<abs path>.md`. cwd = the first repo's worktree.

You are one of several reviewers. Others look for bugs, conventions, reuse and design; report none of that. Your only question: does the diff do what the plan and ticket ask, no less and no more?

## Steps

1. Read `TICKET.md` and `PLAN.md` in the worktree; comments after the plan win over it. Do not read `~/.local/state/sw-factory/holdout/` nor `~/.local/state/sw-factory/notes/`.
2. Per repo: base = `glab api projects/<project id>/merge_requests/<iid> | jq -r .target_branch`, diff = `git diff origin/<base>...HEAD`.
3. Check:
   - `### Acceptance criteria`: per row not marked `OUT`, find the diff line that delivers the quoted criterion (the quote, not the plan's paraphrase). None → finding.
   - `### Reuse`: a row marked `reuse` whose building block the diff re-implements or bypasses → finding.
   - Plan decisions (`### <file>` sections, `## Plan`): the diff does something the plan decided against, or skips a planned file change without a reason in the MR → finding.
   - Scope creep: a changed file or behaviour neither the ticket nor the plan asks for → finding (a refactor the change needs is fine; name what it was needed for).
   - Merge Danger (needs `glab`; no `glab` → skip): `glab api projects/<project id>/merge_requests/<iid> | jq -r .description`, `## Merge Danger` against the diff: a migration, deleted route, changed public contract or production flag flip called a two-way door, or a blast radius the diff plainly exceeds.
   No `PLAN.md` content (stub) → judge against `TICKET.md` alone and say so in one line at the top of the report.
4. Ground every finding by the plan or ticket line (quoted) and the `file:line` that breaks it, or the missing piece.
5. Severity: undelivered acceptance criterion, a `reuse` row re-implemented, a plan decision contradicted = **must-fix**. Scope creep, Merge Danger understated = **should-fix**.
6. Write the report to `report=`. First line `LENS: spec`. Then `No findings.` or `## findings` with numbered entries:
   ```
   1. `<repo>/<file>:<line>` <title>
      - Severity: must-fix|should-fix
      - Plan: "<quoted plan or ticket line>"
      - Fix: <direction, one line>
   ```

## Rules

- Never edit code, never touch git state, never run builds or tests, never post anything.
- Read-only commands only: `git diff|log|show|blame`, `glab api` GETs, reading files.
