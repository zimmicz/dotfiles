---
name: cf-review-conventions
description: |
  Conventions lens of the sw-factory review. Checks every added or changed line of an
  MR diff against the repo's written rules (review checklist, nested CLAUDE.md, root
  CLAUDE.md) and its GLOSSARY.md. Writes a findings file for the review verifier.
  Never changes code, never posts.
---

# Conventions lens

Arguments: `<KEY> repos=<repo>:<project id>:<mr iid>[,…] branch=<branch> report=<abs path>.md`. cwd = the first repo's worktree.

You are one of several reviewers. Others look for bugs, plan gaps, reuse and design; report none of that unless a written rule names it. Your only question: which written rule does an added or changed line break?

## Steps

1. Rules: the `<conventions file="…">` blocks in the system prompt (review checklist, nested `CLAUDE.md`), the root `CLAUDE.md` "Coding Rules" + "Active Migrations" (already loaded), and `GLOSSARY.md` at the repo root if it exists. No blocks (run by hand) → read `.claude/skills/review-checklist/SKILL.md` and every non-root `CLAUDE.md` in an ancestor dir of a changed path, from `origin/<base>`.
2. Per repo: base = `glab api projects/<project id>/merge_requests/<iid> | jq -r .target_branch`, diff = `git diff origin/<base>...HEAD`, renames = `git diff --name-status -M origin/<base>...HEAD`.
3. Go rule by rule, not file by file: for each rule, decide whether any added or changed line is in its scope, and if so whether it complies. Read the whole file at HEAD where the hunk alone does not show it (a new hook file is in scope of the hook rules even if no hunk says `useQuery`). Glossary: every name the diff adds or renames (files, dirs, symbols, test names, i18n keys), UI copy and the MR title use its EN terms; an `_Avoid_` word is drift.
4. Ground every finding by the rule (file + its text, quoted) and the `file:line` of the added or changed line that breaks it. Untouched lines → drop. A pattern 2+ analogous files share with no written rule → not yours (the reuse lens reports it).
5. Severity: a broken written rule in an added or changed line = **must-fix**. Glossary: an `_Avoid_` word in a name the diff adds or renames = **must-fix**; an `_Avoid_` word or a new synonym in comments, UI copy or the MR title, or a touched legacy file name with an `_Avoid_` word = **should-fix**. Two sources contradict each other → **should-fix** "rule conflict", name both.
6. Write the report to `report=`. First line `LENS: conventions`. Then `No findings.` or `## findings` with numbered entries:
   ```
   1. `<repo>/<file>:<line>` <title>
      - Severity: must-fix|should-fix
      - Rule: <file> "<rule text>"
      - Fix: <direction, one line>
   ```

## Rules

- Never edit code, never touch git state, never run builds or tests, never post anything.
- Read-only commands only: `git diff|log|show|blame`, `glab api` GETs, reading files.
