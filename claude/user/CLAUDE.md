- In all interactions and commit messages, be extremely concise and sacrifice grammar for the sake of concision.
- Use caveman mode for all responses.
- Chat language = language of my message (Czech → Czech, English → English).
- Do not use memory as a way of storing knowledge. Use local files instead. If there is no file yet, create it.
- Skills, CLAUDE.md, agent prompts in English → write in Simplified Technical English (ASD-STE100).
- When writing code, do not add any comments. Just write the code.
- Lists the user can reply to (findings, options, questions, review notes) → numbered 1., 2., … Numbers continue across sections. Do not restart at 1.
- When I correct you (wrong tool, wrong approach, "no", "stop", "I told you"), append one terse rule-only bullet before continuing (no user quotes; evidence → `~/.claude/LEARNED-archive.md`): global habit → `~/.claude/LEARNED.md` under `## Learned`; repo-specific → `<repo>/CLAUDE.local.md` under `## Learned`. Skip if already covered.

@LEARNED.md

## Tools

- Shell = zsh (Bash tool too), not bash. Unquoted `$var` no word-split (use arrays / `${=var}`), unmatched glob errors (`nomatch`; quote or `setopt nonomatch`), arrays 1-indexed, `read -p` invalid (`read "x?prompt"`), `=cmd` expands to path. Scripts needing bash → `bash -c` or `#!/usr/bin/env bash`.
- Use `glab` CLI (not `gh`) for all GitLab operations (MRs, issues, pipelines).
- Screenshots/images you take to look at yourself: ≤1280px wide, jpeg. Never Read the same image twice; reuse what you saw.
- `npm run` is aliased to `nr` for all NPM operations. When you try to run a command with `npm run` it returns non zero exit code as a hint to run `nr` instead.

## Plans

- At the end of each plan, give me a list of unresolved tasks questions to answer, if any. Make the questions extremely concise. Sacrificec grammar for the sake of concision.

<!-- CODEGRAPH_START -->

## CodeGraph

Only repos with a `.codegraph/` dir at root are indexed (today: cf-farm-frontend, cf-knowledge-base). Worktrees under `<repo>/.worktrees/` may have their own `.codegraph/`. No `.codegraph/` → skip CodeGraph entirely; indexing is the user's decision.

In indexed repos, use CodeGraph BEFORE grep/find/reading files, and over `ctx_callgraph` for callers/callees/impact (pre-indexed, follows dynamic dispatch, returns source):

- **MCP** `codegraph_explore`: local scope only in the indexed repos + their worktrees (not global, to save RAM). If deferred, load via tool search.
- **Shell** (works anywhere, also when MCP absent): `codegraph explore "<symbol names or question>"`, same output.

<!-- CODEGRAPH_END -->

<!-- lean-ctx -->
<!-- lean-ctx-claude-v13 -->
## LeanCTX (lean-ctx) — Context Gateway for AI agents

Native Grep/Glob are denied by policy. Prefer `ctx_*` MCP tools for project work:
- `ctx_read` for task-relevant exploration (cached structural views)
- `ctx_shell` for shell commands (command-specific output shaping)
- `ctx_search` instead of Grep/rg (compact results)
- `ctx_tree` instead of ls/find (compact directory maps)
- `ctx_glob` instead of Glob (file pattern matching)
- Project edits: `ctx_read` the region (`symbol=`/`lines:N-M`) → `ctx_patch` replace_unique; `anchored:N-M` for line+hash ops; `op=create` for new files; relative paths.

Native `Read` is reserved for the edit gate (read-before-write); explore with `ctx_read`.
Claude auto memory (`~/.claude/projects/<slug>/memory/` — MEMORY.md and topic
files) uses native Read/Edit internally; do NOT call MCP `resources/read` with
file:// URIs (lean-ctx resources are `lean-ctx://context/*` only). Native Delete is fine.

Read modes: anchored (edit), full (verbatim), map (overview), signatures (API), diff (post-edit), lines:N-M (range), auto.
Details live in the `lean-ctx` skill (loads on demand — keep this file lean).
<!-- /lean-ctx -->
