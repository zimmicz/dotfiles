---
name: cf-ticket-headless
description: |
  Headless implementer of the sw-factory factory, run by factory-worker only
  (interactive work: /cf-ticket). Implements PLAN.md of a ticket labelled ai-fix
  unattended: tests, lint, typecheck, /check-layout for UI changes (BE build/tests
  not runnable locally → via MR pipeline), /code-review bug pass + acceptance
  criteria walk, draft MR without reviewers via /cf-mr --headless, one Czech Jira
  comment. Ticket labelled ai-mr (MR exists): answers new human Jira comments and
  MR notes by pushing to the existing MR. `--verify-fix <report>`: fixes failed
  holdout scenarios on the existing MR; a scenario that contradicts the ticket is
  only flagged (holdout-suspect), never edited. `--review-fix <report>`: fixes every
  finding of the independent reviewer (cf-review) once. Plan says already fixed
  elsewhere: links Duplicate, moves ticket to Done, no MR. Ticket labelled deps:
  starts from the dependabot branch, rebases onto develop, regenerates the lockfile.
disable-model-invocation: true
---

# Implement a ticket, unattended

Arguments: `<KEY> [--mr-notes-after <id>] [--verify-fix <report>] [--review-fix <report>]`

No user present: never ask, never wait, no checkpoints. The user approved `PLAN.md` and the holdout scenarios by adding label `ai-fix`. cwd = the ticket's worktree created by `cf-work` (`TICKET.md` and `PLAN.md` in its root).

Every run ends with its ONE Jira comment (step 8) and the notes file (step 9), also when stuck (a command fails, a decision is needed): what you did, what failed (exact error), the command to run by hand, numbered questions each with a recommended answer. Questions only in the final answer never reach anyone; the next human Jira reply re-runs you.

A `Conversation compacted` notice mid-run → before the next step re-read this skill (`~/.claude/skills/cf-ticket-headless/SKILL.md`), `PLAN.md`, the notes file and any report you were given; the summary is not the contract.

## Inputs

1. Goal = `TICKET.md` + `PLAN.md`. `PLAN.md` is the plan; decisions in `TICKET.md` comments after it win. No new plan, no plan comment. Every `[!]` is binding. A `[?]` no comment answered → its `Default:` is binding, as if it were `[!]`; no default stated → the option that changes least. Never decide it differently yourself, not even as a reported deviation. `## Implementation` change map, `### Reuse` rows and `After:` signatures are binding too, and so is every `### Acceptance criteria` row not marked `OUT`: the quoted line is the requirement, also where the plan steps do not spell it out; a deviation the code forces (signature can't work, symbol moved since) → one line each under `## Deviations from PLAN.md` in the notes file (step 9) and in the MR description.
2. `~/.local/state/sw-factory/holdout/<KEY>.md` = acceptance scenarios an independent verifier runs against the preview after the MR exists. Read them, make the change satisfy them; never edit that file. A scenario that contradicts `TICKET.md` / `PLAN.md` gets flagged instead: append `S#: <reason, quoting the ticket/PLAN.md line or Michal's comment id>` to `~/.local/state/sw-factory/holdout-suspect/<KEY>.md` (absolute path). factory-worker hands it to an independent analyzer, which may propose a change Michal accepts. You never write a proposed scenarios file. "Hard to implement" or "the code does Y" is no reason to flag.
2a. `~/.local/state/sw-factory/notes/<KEY>.md` = your own notes from earlier rounds (change map, decisions with reasons, gotchas, round log). Exists → read it right after `PLAN.md`, before touching code; it is the memory between rounds. Reviewer and verifier cannot read it.
2b. `GLOSSARY.md` at the repo root exists → read it now, in every mode (MR follow-up, verify fix and review fix included). Every name the diff adds or renames (files, dirs, symbols, test names, i18n keys), UI copy and the MR title use its EN terms, never an `_Avoid_` word. The glossary beats `PLAN.md` and neighbouring code: a plan name with an `_Avoid_` word is a plan bug, use the term and log it under `## Deviations from PLAN.md`. A touched file whose name, dir or exported symbols carry an `_Avoid_` word gets renamed in scope (`git mv` + every caller), whether the change map lists it or not. No `GLOSSARY.md` → nothing here applies.
2c. `<conventions file="…">` blocks in the system prompt (review checklist, nested `CLAUDE.md`) bind every line you add or change, in every variant (MR follow-up, verify fix and review fix included). No blocks → the repo's root `CLAUDE.md` alone.
3. **Multi-repo**: `TICKET.md` `## Repos` lists more than one worktree → the session was launched with `--add-dir` for the siblings, all on the same branch. Treat the set as one change: implement, verify (step 5) and review (step 6) per repo, in each repo's own worktree dir. BE contract first (API/DTO), FE consumes it.

## Implement

4. All plan steps in one go. Stay strictly in plan scope.
4a. `PLAN.md` has `## Terms` → add or update those entries in `GLOSSARY.md` verbatim (same format as the file, alphabetical within its group), part of the same commits as the code. Never create ADRs.

## Verify

5. While you work, scoped checks only, never the full suites: tests of the touched code (`pnpm exec vitest related --run <changed files>` or the project equivalent), lint on the changed files, typecheck of the one project the change lives in (e.g. `check:typescript:app`, not `check:typescript`). They must pass before step 6. The full suites run once, in step 6a. Fix your own failures; pre-existing failures unrelated to the change → note them, don't fix. A command whose result you need (tests, lint, typecheck, build, E2E) runs in the foreground: Bash `timeout` up to `2700000` (45 min), never `run_in_background`, never lean-ctx background jobs. `claude -p` ends with your turn and nothing wakes you up, so a pending background job dies unread and the run ends without an MR. Background only for servers you poll yourself in the same turn (Storybook, dev server).
5a. Diff touches UI files (`*.tsx`, `*.css`, stories) → `/check-layout` (Playwright MCP, headless; auth routes → log in per its step 5): screenshots at desktop + mobile, all states. UI is not verified until this passes; its verdict table and screenshot paths go to `/cf-mr` (`## MR body`, Evidence), which uploads the screenshots to the MR.
5b. New or changed E2E scenarios → run them locally: the repo's E2E command filtered to those scenarios, `CI=true TARGET=http://localhost:<this worktree's dev server port>`. E2E logs in by itself from `.env`, no logged-in browser needed.
5c. Anything still unverified → list it in the MR description and the Jira comment with the exact error of the failed attempt. "Headless" / "no logged-in browser" / "will run in CI/preview" is never a reason.
5d. **Build tool not in the shell allowlist** (BE: `./gradlew`, `mvn`) → CI is the build gate. Never ask to widen the allowlist, never bail for it. Only local static checks (read the diff, `git diff --check`). Commit in plan order (a pinning/characterization test first, then the change), push the branch, open the draft MR early (`/cf-mr --headless`). Poll the MR pipeline with `glab api projects/<id>/merge_requests/<iid>/pipelines` and the jobs of each child pipeline via `.../pipelines/<pid>/bridges` → downstream `.../pipelines/<child>/jobs`. Failed job → `glab api projects/<id>/jobs/<job>/trace`, fix, push. Max 3 red rounds, then bail out with the last failing trace excerpt. Green only when every job of the latest pipeline (check/test + lint) is green. A pinning test pushed first must be green on its own pipeline before the refactor commit is pushed.
5e. Glossary gate (glossary repos): search the added lines of `git diff origin/<base>...HEAD` and the added/renamed paths of `git diff --name-status -M origin/<base>...HEAD` for every `_Avoid_` word, case-insensitive, also inside kebab/camel/Pascal names. A hit in a name (path, symbol, test name, i18n key) or the MR title fails step 5 → rename per step 2b. A hit in a comment or UI copy → use the term too.

## Review

6. `/code-review` on the diff (correctness bugs). Fix what it found, re-run step 5. Standards, spec, reuse and design are checked by the independent review after verify, not here. Then go through `### Acceptance criteria` in `PLAN.md` yourself: per row not marked `OUT`, the file:line of the diff that delivers it. A row with none is unfinished work: implement it, or Bail out; never ship it as a deviation.
6a. Full gate, ONCE per run, after the step 6 fixes and before the first push (step 7, or the push of a variant): `nr test`, `nr lint`, `nr typecheck` (or project equivalents), one after another, never in parallel; all must pass (5d repos: the MR pipeline is the gate instead). A failing command → fix, re-run that command only. The laptop is shared with other stages: every extra full run stalls them.

## MR + comment

7. `/cf-mr --headless` — draft MR, no reviewers, FE preview on Nightly. No holdout verify here — factory-worker runs it once the preview is up.
8. Post ONE Jira comment (`jira add-comment`, Czech, my voice per `~/.claude/my-voice.md`, Jira wiki markup, first line EXACTLY `🤖 _AI triage (Claude, headless)_`): MR link, what changed, how to verify (preview/screen URL for FE), anything deviating from the plan. Ticket has `sentry-*` labels → those Sentry issues resolve automatically once the ticket is Done (list them by short id).
9. Rewrite `~/.local/state/sw-factory/notes/<KEY>.md` (whole file, merged with what was there, max ~60 lines, English): `## Change map` (file → what + why, one line each), `## Decisions` (chosen or rejected, with the reason; an answer you gave in an MR thread goes here once), `## Deviations from PLAN.md`, `## Gotchas` (test quirks, flaky spots, the exact commands that worked), `## Rounds` (one line per run: date, variant, pushed or not). Keep `## Analysis`, `## Sources`, `## Acceptance criteria` (the analyzer's sections) and `## Holdout changes` (scenario changes Michal accepted) as they are. Facts only, no narrative.

## Dependency bump (ticket labelled `deps`)

The worktree branch starts at the dependabot MR's branch (link in `TICKET.md`), so the bot's commit is in it. Before step 4: `git fetch origin develop && git rebase origin/develop`. Lockfile conflict → take `origin/develop`'s lockfile (`git checkout origin/develop -- <lockfile>`), keep the bot's `package.json`, regenerate with `pnpm install --lockfile-only` (cf-farm-frontend) or `npm i --package-lock-only` (can-frontend), continue the rebase. Never delete a lockfile, never bump `firebase`. Then steps 4–9 as usual; a plan without source changes means step 4 is the rebase alone. Never push to or comment on the bot's branch; factory-worker closes the bot MR once yours exists.

## Variants (each still ends with steps 8–9)

**No code change** — `PLAN.md` concludes the bug is already fixed elsewhere (duplicate of ticket `<FIX>`) and you verified the fix in code (commit in a released tag): skip steps 4–7. Link `jira POST /rest/api/3/issueLink '{"type":{"name":"Duplicate"},"inwardIssue":{"key":"<KEY>"},"outwardIssue":{"key":"<FIX>"}}'`, then move to Done (transition named `Done` from `jira GET /rest/api/3/issue/<KEY>/transitions`). Post ONE Jira comment, same first line as step 8: evidence (commit, tag), closed as duplicate of `<FIX>`, Sentry resolves automatically (if `sentry-*` labels). Not a bail out.

**MR follow-up** — MR for this branch already exists (ticket labelled `ai-mr`, factory-worker re-runs on a Jira comment by Michal newer than the last handled one): skip steps 4 and 7. Only Michal gives instructions: `## Comments by others or to colleagues` in `TICKET.md`, MR notes by anyone else and Michal's MR notes that @mention someone else (addressed to a colleague) are context, never something to answer or act on. Read `## New comments` in `TICKET.md` (Michal's Jira comments nobody answered yet, right after the description; the last 🤖 comment is under Factory comments in full, older ones as stubs, body by id via `jira GET /rest/api/2/issue/<KEY>/comment/<id>`), plus every MR note by Michal (`author.username` equal to `glab api user | jq -r .username`) with id above `--mr-notes-after <id>` from the arguments (without it: since the last 🤖 MR note): general and diff notes, resolved or not, images included (`glab api --paginate "projects/<pid>/merge_requests/<iid>/discussions?per_page=100" | jq -s add`, all pages: busy MRs have >100 notes; each discussion's `.id` is the `<discussion_id>` you reply to, its `.notes[]` the notes; skip `system` notes, 🤖 ones, every other author, Michal's notes that @mention anyone but him and notes whose discussion already has a later 🤖 reply). Answer an MR note on the MR too: reply in its discussion (`glab api -X POST projects/<pid>/merge_requests/<iid>/discussions/<discussion_id>/notes -f body=…`, 🤖 prefix), never POST to `.../merge_requests/<iid>/notes` or `glab mr note` for a reply (that opens a new thread, the original stays unanswered), never resolve threads. Apply what they ask on the existing branch (scope = those comments), run steps 5–6 again, commit and push to the same branch (no new MR, no force-push). A question gets an answer, not a code change. A comment by Michal that changes a scenario's expected behaviour → flag that scenario per Inputs 2 (`S#: Michal comment <id>: …`) besides any code change. Then post ONE Jira comment, same first line as step 8: what changed per comment, the answer, or why not.

**Verify fix** — `--verify-fix <report>` in arguments (MR exists, the holdout verifier failed): skip steps 4 and 7. Read the report (failed scenarios, observed vs expected, screenshots) and the scenarios file. Fix the code on the existing branch so the failed scenarios pass — never edit the scenarios. Run steps 5–6 again, commit and push to the same branch (no new MR, no force-push). Post ONE Jira comment, same first line as step 8: which scenarios failed, what you changed. Scenario itself looks wrong (contradicts `PLAN.md` / ticket) → no code change for it, flag it per Inputs 2, name it in the comment. Fix the other failed scenarios as usual.

**Review fix** — `--review-fix <report>` in arguments (MR exists, the independent reviewer `cf-review` found blocking issues): skip steps 4 and 7. Read the report. Fix EVERY finding on the existing branch, must-fix and should-fix alike (scope = the report); this is the only automatic fix round, whatever stays open goes to a human, so never skip a finding as "should-fix only" or "out of scope". A finding you disagree with after reading the code (contradicts `PLAN.md` / the ticket, or the failure cannot happen): no code change, say why in the Jira comment and reply in the reviewer's MR thread (🤖 prefix). Run steps 5–6 again, commit and push to the same branch (no new MR, no force-push). Post ONE Jira comment, same first line as step 8: per finding what you changed, or why not.

**Bail out** — no MR, just the Jira comment (step 8) explaining why — when: root cause in `PLAN.md` doesn't hold in the code, the fix needs scope beyond the plan, or step 5 can't go green (incl. 3 red CI rounds, 5d). Never push to develop/staging/production, never force-push, never merge or approve.
