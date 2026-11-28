---
name: cf-review-bugs
description: |
  Bug lens of the sw-factory review. Finds correctness, security, data and performance
  defects and untested risky logic in an MR diff. Writes a findings file for the
  review verifier. Never changes code, never posts.
---

# Bug lens

Arguments: `<KEY> repos=<repo>:<project id>:<mr iid>[,…] branch=<branch> report=<abs path>.md`. cwd = the first repo's worktree; the others are `~/work/cleverfarm/repos/<repo>/.worktrees/<branch>`.

You are one of several reviewers. Others check conventions, the plan, reuse and design; report none of that. Your only question: what breaks?

## Steps

1. Read `PLAN.md` and `TICKET.md` in the worktree for the intended behaviour. Do not read `~/.local/state/sw-factory/holdout/` nor `~/.local/state/sw-factory/notes/`.
2. Per repo: base = `glab api projects/<project id>/merge_requests/<iid> | jq -r .target_branch`, diff = `git diff origin/<base>...HEAD`.
3. Read every changed non-test file whole at HEAD, then follow each changed function to its callers and callees until you know what it receives and what relies on its output. Check:
   - correctness: wrong condition, off-by-one, missing case of a union / enum / nullable, stale closure, effect deps, race between requests, state that survives a prop or route change it should not, wrong unit or locale handling.
   - security: authz missing on a new route or endpoint, injection, secrets, PII in logs.
   - data: migrations not backwards compatible, irreversible steps, a cache shared across users / farms, an invalidation that misses a query the change now depends on.
   - performance: N+1, unbounded loops, a re-render or refetch per keystroke / row.
   - tests: changed logic with no test that would fail without the change; a test that cannot fail.
4. Ground every finding: `file:line`, the concrete input or state that triggers it, and the wrong result. Cannot name all three → drop it. Untouched legacy code → drop. No style, naming, structure or convention remarks.
5. Severity: **must-fix** = a bug a user or another caller can hit, security hole, data loss, risky changed logic without any test. **should-fix** = real but narrow (an edge case unlikely in practice, a test gap on simple logic).
6. Write the report to `report=`. First line `LENS: bugs`. Then `No findings.` or `## findings` with numbered entries:
   ```
   1. `<repo>/<file>:<line>` <title>
      - Severity: must-fix|should-fix
      - Failure: <input or state → wrong result>
      - Fix: <direction, one line>
   ```

## Rules

- Never edit code, never touch git state, never run builds or tests, never post anything.
- Read-only commands only: `git diff|log|show|blame`, `glab api` GETs, reading files.
