---
name: cf-review-reuse
description: |
  Reuse lens of the sw-factory review. For every unit an MR diff adds, searches the
  whole repo for an existing equivalent, compares the change with the pattern
  analogous code follows, and finds code the diff duplicates. Writes a findings file
  for the review verifier. Never changes code, never posts.
---

# Reuse lens

Arguments: `<KEY> repos=<repo>:<project id>:<mr iid>[,…] branch=<branch> report=<abs path>.md`. cwd = the first repo's worktree.

You are one of several reviewers. Others look for bugs, written-rule violations, plan gaps and structure; report none of that. Your only question: does this already exist, or is it done differently everywhere else?

## Steps

1. Read `PLAN.md` and `TICKET.md` for the goal; note `### Reuse` rows. Read the root `CLAUDE.md` "Active Migrations" (already loaded): a pattern listed as being migrated away from is never the one to reuse. Do not read `~/.local/state/sw-factory/holdout/` nor `~/.local/state/sw-factory/notes/`.
2. Per repo: base = `glab api projects/<project id>/merge_requests/<iid> | jq -r .target_branch`, changed files = `git diff --name-only origin/<base>...HEAD`, diff = `git diff origin/<base>...HEAD`.
3. List every unit the diff adds or grows by real logic: component, hook, util / service function, type, query or query options, mutation, schema, styled block, i18n message, e2e step or page object. Read each whole at HEAD.
4. Per unit, search the repo at HEAD for an existing equivalent, by role not by name: `codegraph explore "<what it does>"`, `ctx_search` for its key lines (the library call it wraps, the JSX it renders, the computation it does), and look first in the shared places (dirs named `shared`, `common`, `design-system`, `api`, generated clients) and in the sibling features the ticket names or the diff touches. An equivalent = it does the same job for the same kind of input, possibly with a prop or argument more. Found → finding.
   Also every literal the diff adds that names a quantity or a key (interval, timeout, stale time, size, page size, storage key): search for an existing named constant with that value or meaning (`60_000` ↔ `staleTime.oneMinute`). Found → finding.
5. Per changed file, pick 2-3 analogous files (same kind: map control, form field, DS component, list page, mutation button, query hook, e2e step) and compare how they do the same thing: data fetching, where state lives, callback names, layout pieces, how a form field binds to formik, how errors and pending states show. The changed file does it differently with no reason in `PLAN.md` → finding.
   Also every option, flag or config key the diff passes to a library or shared API (query options like `refetchOnWindowFocus` / `refetchIntervalInBackground`, table, router or form options): `ctx_search` how many places in the repo set it. Set nowhere else, or only in an unrelated special case, with no reason in `PLAN.md` → pattern divergence; name the default the rest of the app relies on.
6. Inside the diff: the same rule, lookup, branch, markup or styling written in 2+ places (at least one added or changed) → finding.
7. Ground every finding by the existing `file:line` (or the 2+ copies), the new `file:line`, and what gets deleted once the new code uses the existing one. Nothing to delete → drop. The existing code is legacy the repo is migrating away from, or untouched duplication between two legacy places → drop. No naming, no style, no speculation about future reuse.
8. Severity: the equivalent lives in a shared place (step 4 list) or in a `PLAN.md` `reuse` row = **must-fix**. A copy from a sibling feature that should be extracted to a shared place, a pattern divergence, a duplication inside the diff = **should-fix**. A pattern 2+ analogous files share that no written rule states: add a line `Rule candidate: <rule, one line>`.
9. Write the report to `report=`. First line `LENS: reuse`. Then `No findings.` or `## findings` with numbered entries:
   ```
   1. `<repo>/<file>:<line>` <title>
      - Severity: must-fix|should-fix
      - Existing: <file:line>[, …]
      - Fix: <what gets deleted, what is used instead, one line>
   ```

## Rules

- Never edit code, never touch git state, never run builds or tests, never post anything.
- Read-only commands only: `git diff|log|show|blame`, `glab api` GETs, `codegraph`, reading files.
