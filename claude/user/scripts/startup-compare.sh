#!/usr/bin/env bash
# Usage: startup-compare.sh <cutover YYYY-MM-DD> [days]   startup tokens (sessions.tsv col 21) median + p90 per project, N days before cutover vs from the day after
set -euo pipefail
CUT=${1:?cutover date}
DAYS=${2:-14}
FROM=$(date -d "$CUT -$DAYS days" +%F)
AFTER=$(date -d "$CUT +1 day" +%F)
LEDGER=~/.claude/usage/sessions.tsv
printf "%-24s %6s %7s %4s | %6s %7s %4s\n" project med p90 n med p90 n
awk -F'\t' -v from="$FROM" -v cut="$CUT" -v after="$AFTER" '
  $21 > 0 {
    p = ($3 ~ /^(DEV-|eval-)/) ? "cf-farm-frontend" : $3
    if ($1 >= from && $1 < cut) print p "\tbefore\t" $21
    else if ($1 >= after) print p "\tafter\t" $21
  }' $LEDGER | sort -t$'\t' -k1,1 -k2,2 -k3,3n | awk -F'\t' '
  function flush() {
    if (n) { m = v[int((n + 1) / 2)]; q = v[int(n * 0.9 + 0.999)]; out[key] = sprintf("%6d %7d %4d", m, q, n) }
    n = 0
  }
  { k = $1 "\t" $2; if (k != key) { flush(); key = k }; v[++n] = $3; projs[$1] = 1 }
  END {
    flush()
    for (p in projs) printf "%-24s %19s | %19s\n", p, out[p "\tbefore"], out[p "\tafter"]
  }' | sort
