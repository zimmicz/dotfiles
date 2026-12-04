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

### Result 2026-12-04 (90 runs, sonnet, `~/work/cleverfarm/agents/ctx-bench`, `zsh report.sh`)

| Arm | mean score | sum cost | startup ctx | med tools | med peak ctx | fix1 pass |
| --- | --- | --- | --- | --- | --- | --- |
| A none | 0.88 | $2.84 | 29.3k | 6 | 40k | 1/3 |
| B lean-ctx | 0.94 | $2.76 | 32.6k | 11 | 46k | 2/3 |
| C codegraph | 0.89 | $3.13 | 31.4k | 5 | 54k | 1/3 |
| D both + rule | 0.94 | $2.71 | 34.7k | 6 | 50k | 2/3 |
| E both + hook | 0.99 | $2.92 | 38.6k | 5 | 54k | 3/3 |

- Score spread comes only from fix1; fix2 + 4 read tasks pass in every arm (too easy, no signal). n=3 → fix1 differences are noise-level
- Cost spread ±8%, no clear winner. Coexistence OK: no conflicts, D/E use both tools
- codegraph cuts tool calls on flow tasks (flow1: C 2, A 4, B 12) but raises peak ctx (+8–14k)
- E prompt hook: +3.9k startup vs D
- Bench caveat: lean-ctx Bash rewrite (`/home/zimmi/.local/bin/lean-ctx -c …`) not matched by `Bash(lean-ctx:*)` → some vitest runs denied in B/D/E; no isolation probe was run
- Next if wanted: harder read tasks (multi-hop, ~0.5 baseline score), n=5 on fix tasks

### Round 2 2026-12-04 (120 runs, `results2/`, tasks fix1, fix3-5, hflow1-2, himpact1-2)

| Arm | fix pass | read score | cost | med peak ctx |
| --- | --- | --- | --- | --- |
| A none | 10/12 | 95% | $4.39 | 46k |
| B lean-ctx | 8/12 | 96% | $5.05 | 52k |
| C codegraph | 10/12 | 96% | $5.39 | 59k |
| D both + rule | 7/12 | 97% | $5.21 | 60k |
| E both + hook | 10/12 | 98% | $5.48 | 61k |

- Plain tools (A): same correctness as C/E, 15-25% cheaper, lowest context. lean-ctx arms (B, D) fix fewer bugs
- fix1 both rounds: E 6/6, others 2-3/6 (only stable signal for E)
- Hard read tasks still at ceiling (95-98%) → reading is not where the tools differ
- Why codegraph does not pay off here: `codegraph_explore` result avg 25k chars (Read 3k, Grep 2.3k) stays in context; agents still re-check with Grep/Bash after it; 11 of 237 file blocks are `app/generated/api/*`. Matches README note (+80% residual context; savings only when the baseline needs 28-43 calls, even at 7) and codegraph issue #1700 (baseline with CLAUDE.md rules: calls −2/task, cost +$0.13/task, explore ~21.7k chars vs ~4.6k bounded Read). Knobs: `maxFiles` param on explore, `deprioritize` in `codegraph.json`, `alwaysLoad`, routing heuristic: identifier/flow/concept → explore, string literal/flag → Grep
- Isolation leak: probe shows user CLAUDE.md (CodeGraph/LeanCTX rules) loaded in every arm, also in round 1; `--setting-sources project,local` does not drop it. Leak pushes A toward tools it does not have → A result is conservative

## lean-ctx accounting (inspected 2026-11-30)

- Report read `~/.local/state/lean-ctx/events.jsonl`, frozen since 2026-11-21 (3.12 upgrade) → fixed: `~/.local/share/lean-ctx/metering.jsonl`
- Nov: 44.8M original tool tokens, lean-ctx claims 29.1M saved; capped at native Read's 25k per call: 14.6M
- Inflation: 161 ctx_read calls (>20k saved each) = 18.1M of the 28.3M ctx_read claim; top files are book .txt dumps and `app/generated/api/agroevidence.ts` (~145k tokens/read), which a native Read would never send whole
- ctx_shell 8% compression (5.9M → 5.5M), cli_shell 5%, 10,364 native shell passthroughs unmetered; value is in reads, not shell
- Native Read 5870 vs ctx_read 5859 calls; only ~5% of Read files were also ctx_read in the same session (double reads rare)
- Own overhead: lean-ctx reports +2.75k tokens/turn injected; × 65k Nov requests ≈ 179M cache-read tokens. Rough benefit: 14.6M × ~15 remaining turns ≈ 220M. Near break-even, unproven without the benchmark

## Other cuts (from the 2026-11-30 audit)

- [x] codegraph prompt hook: KEPT (2026-12-04 decision; no-op outside indexed repos, value open until benchmark arm C vs E)
- [x] MCP servers (2026-11-30): cf-farm-frontend `.claude/settings.local.json` `enabledMcpjsonServers` = `["playwright"]` (main + worktrees having the key). Dropped atlassian, GitLab, local sentry, playwright-test, figma. 30d calls: playwright 7951, figma 7, playwright-test 4, atlassian 4, sentry 0, GitLab 0. Re-enable figma for design work via `/mcp`
- [x] (2026-12-04: Notion, Meetings, Data kept by user; Sentry → repo MCP, Drive → kb only) claude.ai connectors: disconnect Notion (0 calls/30d, 77 tools), Claude Data (0), Meetings (1), Excalidraw / Cloudflare / BigQuery / Google Docs / UXKIN / FutureAILeader (0, unauthenticated). Keep Sentry (377), Calendar (12), Drive, Slack
- [x] Skills (2026-11-30): `disable-model-invocation: true` on the 7 factory skills (headless `/name` verified with a probe skill), ponytail plugin off. Slack plugin kept: cf-release + cf-planning post through it (30+ calls/30d)
- [x] (2026-12-04: `skillOverrides` does not apply to plugin skills, mattpocock kept whole) Skill listing is over budget: many skills listed without description (tdd, diagnosing-bugs, review-checklist, mr-smoke, …). Candidates for `skillOverrides` "off": unused mattpocock (wizard, codebase-design, setup-pre-commit, scaffold-exercises, migrate-to-shoehorn, git-guardrails-claude-code, writing-for-agents), cf-dyn-env config/aws (team plugin), anthropic-skills:* (claude.ai account setting)
- [x] LEARNED.md (2026-11-30): 82 → 42 bullets, 20k → 8.6k chars; quotes in LEARNED-archive.md (not loaded); workflow rules into `## Learned` of cf-mr / cf-ticket / cf-work; nightly-reflection.sh: rule-only bullets, evidence to the archive, WORKFLOW-ONLY class, compaction whenever over 50
- [x] CLAUDE.local.md (2026-11-30, cf-farm-frontend): 22 → 13 rule-only bullets, 5.4k → 2.4k chars; quotes to LEARNED-archive.md; cucumber publish bullet dropped (DEV-3427 landed); headless check-layout rule into cf-ticket-headless step 5a; nightly repo lessons rule-only
- [x] ponytail plugin off (2026-11-30, by Michal)
- [ ] Deny unused built-in tools, verify with `/context` that deny strips them (~1-2k)
- [x] usage-report.sh (2026-11-30): startup tokens (input of the first main-thread request; `/context` undercounts, 59.4k shown vs 94.8k sent in the audit session), codegraph / lean-ctx lookup / Read calls (incl. subagents), codegraph hook injections + chars. New columns appended: sessions.tsv 21-25 (startup, cg, lctx, read, hook chars), daily.tsv 15-20 (startup median, cg, lctx, read, hook chars, hook count). Summary line in md + slack. Backfill: `usage-report.sh --month`
- [ ] Dashboard (usage-dashboard.html): startup median trend + lookup mix chart from the new columns
- [x] Disk only: ~39 stale `~/.claude/plugins/cache/temp_git_*` dirs (gone; last one removed 2026-12-04)

## Audit 2026-12-04 (cutover 2026-12-04, commits 82a6971..50e89e1)

Startup tokens before (14 days to 2026-12-03, `scripts/startup-compare.sh 2026-12-04 14`), median / p90 / n: cf-farm-frontend 62.5k / 73.1k / 1122 · sw-factory 77.3k / 79.0k / 77 · repos 76.9k / 79.8k / 26 · dotfiles 75.8k / 78.8k / 16 · ~ 54.6k / 55.6k / 36 · can-frontend 53.4k / 69.0k / 59.

- [x] Auto-memory off (`autoMemoryEnabled: false`), 181 memory files → `~/.config/cleverfarm/reference.md` (private, pointer in `claude/repos/CLAUDE.md`), repo `CLAUDE.local.md`, retro log `~/.config/cleverfarm/workflow-retro-log.md`. Backup `~/.local/state/claude-memory-backup-2026-12-04.tgz`
- [x] LEARNED.md + dotfiles CLAUDE.local.md rule-only, quotes → LEARNED-archive.md; CLAUDE.md correction rule says rule-only
- [x] CLAUDE.md: CodeGraph section generic (any `.codegraph/`, parent fallback), lean-ctx block 1 line, caveman line dropped (plugin hook does it; factory/read-it-later now really run without caveman)
- [x] CodeGraph MCP per path: `bin/cg-enable` (+ `--list`, `--prune`), cf-work calls it per worktree. Existing worktrees: run `cg-enable ~/work/cleverfarm/repos/*/.worktrees/*(/N)` by hand. Prompt hook kept (already no-op outside indexed repos)
- [x] Sentry: claude.ai connector denied; cf-farm-frontend `.mcp.json` `sentry` server (OAuth via `/mcp`), factory via `SENTRY_MCP`; `bin/fe-mcp-enable` for FE worktrees (cf-work calls it). Tag `sw-factory-pre-sentry-mcp-2026-12-04`. Analysis stage untested until next Sentry ticket
- [x] Google Drive only in cf-knowledge-base: `bin/mcp-scope` + `claude/user/mcp-scope.tsv`, SessionStart hook. Check durability: `mcp-scope --dry-run` vs `jq` count of disabledMcpServers
- [x] Sentry + Drive off in `~`, dotfiles (`/mcp`)
- [x] cf-planning, cf-release only in cf-knowledge-base (`settings.local.json`). Slack plugin kept everywhere (used in FE, sw-factory)
- [x] lean-ctx allow: setopt, cg-enable, mcp-scope, fe-mcp-enable (`claude` not allowed, by choice)
- [x] Cleanup: old lean-ctx/rtk hooks, RTK.md, settings.json.bak-doctor, .ponytail-active, slack 1.4.1 + ralph-loop cache; ponytail + ralph-loop uninstalled; FE `settings.local.json` allow 60 → 1 (`.bak` next to it)
- Kept on purpose: Atlassian MCP (Confluence reads, cf-mr, cf-eod worklogs), Notion, Meetings, Data, mattpocock-skills whole (`skillOverrides` does not apply to plugin skills)
- [ ] After-measurement ≥ 2026-12-11: `scripts/startup-compare.sh 2026-12-04 14`, add after column here
- [x] Benchmark lean-ctx vs codegraph: run 2026-12-04, inconclusive (see Result above)
- [x] CodeGraph removed 2026-12-04: CLAUDE.md, settings (hook, allow), factory (tag `sw-factory-pre-no-codegraph-2026-12-04`), `cg-enable`, cf-work, install.sh, `~/.claude.json` entries (backup `~/.local/state/claude.json.bak-nocg-2026-12-04`), 99 `.codegraph/` indexes (8.8 GB), npm package + `~/.codegraph` (v1.5.0). cf-farm-frontend: DEV-4094, MR !4683. lean-ctx kept
