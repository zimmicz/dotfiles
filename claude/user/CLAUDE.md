- In all interactions and commit messages, be extremely concise and sacrifice grammar for the sake of concision.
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

Repo is indexed when `.codegraph/` exists in it or in a parent dir (worktrees fall back to the main repo index). Not indexed → skip CodeGraph; indexing is the user's decision (`cg-enable <path>`).

In indexed repos, CodeGraph is the primary tool: use it BEFORE grep/find/reading files, and over `ctx_callgraph` for callers/callees/impact.

- **MCP** `codegraph_explore` (deferred → load via tool search). Registered per path by `cg-enable` / `cf-work`.
- **Shell** when MCP absent: `codegraph explore "<symbols or question>"`, same output.

<!-- CODEGRAPH_END -->

<!-- lean-ctx -->
<!-- lean-ctx-claude-v13 -->
## LeanCTX

Native Grep/Glob are denied. Explore with `ctx_*` tools (routing: lean-ctx MCP instructions; details: `lean-ctx` skill). Native `Read` only as edit gate.
<!-- /lean-ctx -->
