# Token usage TODO

Session-start context: ~59k tokens (`/context`, 2026-11-30, cf-farm-frontend).

## Baseline 2026-11-30 (30 days, all `~/.claude/projects` transcripts)

| Lookup tool | Calls |
| --- | --- |
| `Read` | 2819 |
| `ctx_read` | 2401 |
| `ctx_search` | 1634 |
| `codegraph_explore` (MCP) | 180 |
| `codegraph explore` (CLI) | 63 |

- codegraph prompt hook: 935 injections, 3.96M chars (~1.07M tokens), 310 over 4k chars
- sw-factory streams (87 tickets): 0 MCP codegraph calls, 2 CLI

## Benchmark lean-ctx vs codegraph (parked, cost)

Goal: can they coexist, does a routing rule beat either alone.

- Runner: headless `claude -p`, `--strict-mcp-config`, own `--settings` per arm (lean-ctx hooks are global), block the CLI of the tool missing in an arm
- Arms: A none · B lean-ctx · C codegraph MCP, no hook · D both + routing rule · E both + prompt hook (today)
- Routing rule for D: structural questions (where/how/flow/impact) → `codegraph_explore`; known file read/edit, text search, shell → lean-ctx; no `ctx_compose` / `ctx_callgraph` in indexed repos
- Tasks: 6 from past cf-farm-frontend tickets (2 flow, 2 impact, 2 find+fix vs known diff)
- Metrics, median of 3: tokens, cost, tool calls, time, residual context, correctness vs reference answer
- Cost: 72-90 runs, ~$40-90, serial, ~2-3 h
- Home: `~/work/cleverfarm/agents/ctx-bench/`
- Reference method: codegraph README benchmarks (CLI blocked in both arms, 26/28 control runs contaminated without it)

## lean-ctx accounting (inspected 2026-11-30)

- Report read `~/.local/state/lean-ctx/events.jsonl`, frozen since 2026-11-21 (3.12 upgrade) → fixed: `~/.local/share/lean-ctx/metering.jsonl`
- Nov: 44.8M original tool tokens, lean-ctx claims 29.1M saved; capped at native Read's 25k per call: 14.6M
- Inflation: 161 ctx_read calls (>20k saved each) = 18.1M of the 28.3M ctx_read claim; top files are book .txt dumps and `app/generated/api/agroevidence.ts` (~145k tokens/read), which a native Read would never send whole
- ctx_shell 8% compression (5.9M → 5.5M), cli_shell 5%, 10,364 native shell passthroughs unmetered; value is in reads, not shell
- Native Read 5870 vs ctx_read 5859 calls; only ~5% of Read files were also ctx_read in the same session (double reads rare)
- Own overhead: lean-ctx reports +2.75k tokens/turn injected; × 65k Nov requests ≈ 179M cache-read tokens. Rough benefit: 14.6M × ~15 remaining turns ≈ 220M. Near break-even, unproven without the benchmark

## Other cuts (from the 2026-11-30 audit)

- [ ] codegraph prompt hook: remove or replace by a one-line PreToolUse hint (Serena pattern)
- [x] MCP servers (2026-11-30): cf-farm-frontend `.claude/settings.local.json` `enabledMcpjsonServers` = `["playwright"]` (main + worktrees having the key). Dropped atlassian, GitLab, local sentry, playwright-test, figma. 30d calls: playwright 7951, figma 7, playwright-test 4, atlassian 4, sentry 0, GitLab 0. Re-enable figma for design work via `/mcp`
- [ ] claude.ai connectors (manual, claude.ai settings): disconnect Notion (0 calls/30d, 77 tools), Claude Data (0), Meetings (1), Excalidraw / Cloudflare / BigQuery / Google Docs / UXKIN / FutureAILeader (0, unauthenticated). Keep Sentry (377), Calendar (12), Drive, Slack
- [x] Skills (2026-11-30): `disable-model-invocation: true` on the 7 factory skills (headless `/name` verified with a probe skill), ponytail plugin off. Slack plugin kept: cf-release + cf-planning post through it (30+ calls/30d)
- [ ] Skill listing is over budget: many skills listed without description (tdd, diagnosing-bugs, review-checklist, mr-smoke, …). Candidates for `skillOverrides` "off": unused mattpocock (wizard, codebase-design, setup-pre-commit, scaffold-exercises, migrate-to-shoehorn, git-guardrails-claude-code, writing-for-agents), cf-dyn-env config/aws (team plugin), anthropic-skills:* (claude.ai account setting)
- [x] LEARNED.md (2026-11-30): 82 → 42 bullets, 20k → 8.6k chars; quotes in LEARNED-archive.md (not loaded); workflow rules into `## Learned` of cf-mr / cf-ticket / cf-work; nightly-reflection.sh: rule-only bullets, evidence to the archive, WORKFLOW-ONLY class, compaction whenever over 50
- [x] CLAUDE.local.md (2026-11-30, cf-farm-frontend): 22 → 13 rule-only bullets, 5.4k → 2.4k chars; quotes to LEARNED-archive.md; cucumber publish bullet dropped (DEV-3427 landed); headless check-layout rule into cf-ticket-headless step 5a; nightly repo lessons rule-only
- [x] ponytail plugin off (2026-11-30, by Michal)
- [ ] Deny unused built-in tools, verify with `/context` that deny strips them (~1-2k)
- [x] usage-report.sh (2026-11-30): startup tokens (input of the first main-thread request; `/context` undercounts, 59.4k shown vs 94.8k sent in the audit session), codegraph / lean-ctx lookup / Read calls (incl. subagents), codegraph hook injections + chars. New columns appended: sessions.tsv 21-25 (startup, cg, lctx, read, hook chars), daily.tsv 15-20 (startup median, cg, lctx, read, hook chars, hook count). Summary line in md + slack. Backfill: `usage-report.sh --month`
- [ ] Dashboard (usage-dashboard.html): startup median trend + lookup mix chart from the new columns
- [ ] Disk only: ~39 stale `~/.claude/plugins/cache/temp_git_*` dirs
