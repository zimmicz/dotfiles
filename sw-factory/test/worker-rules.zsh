#!/bin/zsh
set -u
W=${0:A:h:h}/bin/factory-worker
source <(sed -n '/^DATA_RE=/,/^}/p' $W)
source <(grep '^POSTED_RE=' $W)
source <(grep '^stage_mem()' $W)
source <(grep '^hold_fillers()' $W)
source ${0:A:h:h}/lib/common.zsh
source <(grep -E '^(BLOCKERS_JQ|BE_MRS_JQ|ENV_PICK_JQ|JOBS_GREEN_JQ)=' $W)
T=$(mktemp -d)
trap 'rm -rf $T' EXIT
fails=0
check() { [[ "$2" == "$3" ]] && echo "ok   $1" || { echo "FAIL $1: got '$2' want '$3'"; fails=1 } }

check "MemoryHigh per stage" "$(for s in impl rfix mr verify review; do stage_mem $s; done | paste -sd' ')" "7G 7G 6G 5G 4G"

check "fillers held, others kept" "$(print -l "impl DEV-1 r" "review DEV-2 r" "env env-DEV-2 DEV-2 5" "impl DEV-12 r" "done DEV-3" | hold_fillers "DEV-2 DEV-3" | paste -sd,)" "impl DEV-1 r,impl DEV-12 r,done DEV-3"

print -l 'VERDICT: blocked' 'S1 Map: pass — ok' 'S7 Group: blocked — DATA: no group fixture' 'S8 Telematics: blocked — DATA: missing machine' >$T/data
check "data-only → ids" "$(data_only $T/data)" "S7,S8"

print -l 'VERDICT: blocked' 'S1 Map: pass — ok' 'S2 X: blocked — ENV: Playwright CONNECT_TIMEOUT' 'S3 Y: blocked — DATA: none' >$T/env
check "ENV block → not data-only" "$(data_only $T/env; echo $?)" "1"

print -l 'VERDICT: blocked' 'S1 Map: blocked — DATA: none' >$T/nopass
check "no pass → not data-only" "$(data_only $T/nopass; echo $?)" "1"

print -l 'VERDICT: fail' 'S1 Map: pass — ok' 'S2 X: fail — wrong colour' 'S3 Y: blocked — DATA: none' >$T/fail
check "fail → not data-only" "$(data_only $T/fail; echo $?)" "1"

print -l 'VERDICT: blocked' 'S1 Map: pass — ok' 'S2 X: blocked — DATA: none' 'S3 Y: not run — verifier stopped' >$T/stopped
check "not run → not data-only" "$(data_only $T/stopped; echo $?)" "1"

print -l '## S1: Multi-company user loads users' 'Given: x' '' '## S2: Dropdown lists the other company' 'Given: y' >$T/h1
print -l 'S1: Klik na parcelu' 'Given: x' '' 'S2: Změna plodiny' >$T/h2
check "can-frontend ## headings" "$(sed -nE "$NOPREVIEW_SED" $T/h1 | head -1)" "S1 Multi-company user loads users: blocked — NO PREVIEW: can-frontend has no reachable preview, check by hand"
check "can-frontend plain headings" "$(sed -nE "$NOPREVIEW_SED" $T/h2 | tail -1)" "S2 Změna plodiny: blocked — NO PREVIEW: can-frontend has no reachable preview, check by hand"
posted() { print -r -- "$1" | grep -qE "$POSTED_RE" && echo yes || echo no }
check "posted: MR note" "$(posted '10:01:02 🔧 Bash {"command":"glab mr note 4526 -m \"🤖 …"}')" yes
check "posted: thread reply" "$(posted '10:01:02 🔧 Bash {"command":"glab api -X POST projects/1/merge_requests/2/discussions/abc/notes -f body=x"}')" yes
check "posted: jira comment" "$(posted '10:01:02 🔧 Bash {"command":"jira POST /rest/api/2/issue/DEV-1/comment x"}')" yes
check "posted: push" "$(posted '10:01:02 🔧 Bash {"command":"git push origin DEV-1-x"}')" yes
check "not posted: read threads" "$(posted '10:01:02 🔧 Bash {"command":"glab api projects/1/merge_requests/2/discussions?per_page=100"}')" no
check "not posted: list notes" "$(posted '10:01:02 🔧 Bash {"command":"glab mr note list 4526"}')" no
check "not posted: read issue" "$(posted '10:01:02 🔧 Bash {"command":"jira GET /rest/api/2/issue/DEV-1"}')" no
LINKS='{"fields":{"issuelinks":[
 {"type":{"inward":"is blocked by"},"inwardIssue":{"key":"DEV-1","fields":{"status":{"name":"Review","statusCategory":{"key":"indeterminate"}}}}},
 {"type":{"inward":"is blocked by"},"inwardIssue":{"key":"DEV-2","fields":{"status":{"name":"On nightly","statusCategory":{"key":"indeterminate"}}}}},
 {"type":{"inward":"is blocked by"},"inwardIssue":{"key":"DEV-3","fields":{"status":{"name":"Done","statusCategory":{"key":"done"}}}}},
 {"type":{"inward":"is blocked by"},"outwardIssue":{"key":"DEV-4","fields":{"status":{"name":"Review","statusCategory":{"key":"indeterminate"}}}}},
 {"type":{"inward":"relates to"},"inwardIssue":{"key":"DEV-5","fields":{"status":{"name":"Review","statusCategory":{"key":"indeterminate"}}}}}]}}'
check "blockers: only open is-blocked-by" "$(jq -r "$BLOCKERS_JQ" <<<$LINKS | paste -sd, -)" "DEV-1"
MRS='[{"state":"opened","source_branch":"DEV-3809-pasture-action","references":{"full":"cleverfarm/cleverfarm/agroevidence!1826"}},
 {"state":"opened","source_branch":"DEV-3873-fe-pasture-form","references":{"full":"cleverfarm/cleverfarm/cf-farm-frontend!4557"}},
 {"state":"merged","source_branch":"DEV-38099-other","references":{"full":"cleverfarm/cleverfarm/agroevidence!1"}},
 {"state":"merged","source_branch":"dev-3809-fix","references":{"full":"cleverfarm/cleverfarm/cf-gateway!7"}}]'
check "BE MRs: branch prefix, no FE" "$(jq -r --arg k dev-3809 "$BE_MRS_JQ" <<<$MRS | paste -sd, -)" "opened agroevidence,merged cf-gateway"
check "BE MRs: FE only → none" "$(jq -r --arg k dev-3873 "$BE_MRS_JQ" <<<$MRS)" ""
ENVS='[{"name":"dynamic/dev-3657-pasture"},{"name":"dynamic/dev-36570-x"},{"name":"dynamic/dev-3809"},{"name":"dynamic/dev-3830-catalogue"}]'
check "env pick: epic prefix" "$(jq -r --args "$ENV_PICK_JQ" dev-3657 <<<$ENVS | paste -sd, -)" "dev-3657-pasture"
check "env pick: epic + dep" "$(jq -r --args "$ENV_PICK_JQ" dev-3657 dev-3809 <<<$ENVS | paste -sd, -)" "dev-3657-pasture,dev-3809"
check "env pick: none" "$(jq -r --args "$ENV_PICK_JQ" dev-4000 <<<$ENVS)" ""

source <(sed -n '/^env_push() {/,/^}/p;/^env_fe_fresh() {/,/^}/p' $W)
REPOS=$T/repos LOG_DIR=$T/state STATE=up
mkdir -p $LOG_DIR
FW=$REPOS/cf-farm-frontend/.worktrees/DEV-1-fe
git init -q $FW && git -C $FW -c user.name=t -c user.email=t@t commit -q --allow-empty -m a
HD=$(git -C $FW rev-parse HEAD)
ticket_env() { echo envx }
env_state() { echo $STATE }
info() { : }
env_push DEV-1 "DEV-1-fe $HD"
check "env push: FE head unchanged → nothing" "$(cat $LOG_DIR/DEV-1.env-redeploy 2>/dev/null)" ""
STATE=gone env_push DEV-1 "DEV-1-fe old"
check "env push: env not up → nothing" "$(cat $LOG_DIR/DEV-1.env-redeploy 2>/dev/null)" ""
env_push DEV-1 "DEV-1-fe old"
check "env push: FE moved → redeploy line + head" "$(cat $LOG_DIR/DEV-1.env-redeploy)" "RUN redeploy envx FRONTEND=true FE_BRANCH=DEV-1-fe"$'\n'$HD
rm $LOG_DIR/DEV-1.env-redeploy
env_push DEV-1 "DEV-1-fe old"
check "env push: same head twice → once" "$(cat $LOG_DIR/DEV-1.env-redeploy 2>/dev/null)" ""

env_last_pipe() { echo $LAST }
LAST=77
check "env fresh: no marker → deploy" "$(env_fe_fresh DEV-1 envx; echo $?)" "1"
echo "77 $HD" >$LOG_DIR/DEV-1.env-fe
check "env fresh: our pipeline, same head → skip deploy" "$(env_fe_fresh DEV-1 envx; echo $?)" "0"
LAST=78
check "env fresh: other deploy since → deploy" "$(env_fe_fresh DEV-1 envx; echo $?)" "1"
LAST=77
git -C $FW -c user.name=t -c user.email=t@t commit -q --allow-empty -m b
check "env fresh: head moved → deploy" "$(env_fe_fresh DEV-1 envx; echo $?)" "1"
LAST=""
echo "77 $(git -C $FW rev-parse HEAD)" >$LOG_DIR/DEV-1.env-fe
check "env fresh: lookup failed → deploy" "$(env_fe_fresh DEV-1 envx; echo $?)" "1"
source <(sed -n '/^unreview() {/,/^}/p;/^unverify() {/,/^}/p' $W)
limit_bail() { : }
jira() { print -r -- "$3" >>$T/jira }
UNVERIFIED=$T/unv; mkdir -p $UNVERIFIED; touch $UNVERIFIED/DEV-1.md
unreview DEV-1
check "unreview: only review + quiz labels" "$(jq -r '.update.labels[].remove' $T/jira | sort | paste -sd, -)" "ai-quizzed,ai-reviewed"
rm $T/jira
unverify DEV-1
check "unverify: all six labels" "$(jq -r '.update.labels[].remove' $T/jira | sort | paste -sd, -)" "ai-quizzed,ai-reviewed,ai-review-findings,ai-verified,ai-verify-failed,ai-verify-retry"
check "unverify: file removed" "$(test -e $UNVERIFIED/DEV-1.md; echo $?)" "1"
check "jobs green: own cf-factory failed, real jobs ok" "$(jq -e "$JOBS_GREEN_JQ" <<<'[{"status":"success"},{"status":"manual"},{"status":"failed","allow_failure":true}]' >/dev/null; echo $?)" "0"
check "jobs green: real job failed" "$(jq -e "$JOBS_GREEN_JQ" <<<'[{"status":"success"},{"status":"failed","allow_failure":false}]' >/dev/null; echo $?)" "1"
source <(sed -n '/^released() {/,/^}/p;/^relabel() {/,/^}/p' $W)
rm -f $T/jira
mkdir -p $LOG_DIR/DEV-1.verify-media $LOG_DIR/DEV-1.layout-media $LOG_DIR/DEV-2.verify-media; touch $LOG_DIR/DEV-1.log $LOG_DIR/DEV-1.verify.md
released DEV-1
check "released: ai-done added" "$(jq -r '.update.labels[].add' $T/jira)" "ai-done"
check "released: media gone" "$(setopt nonomatch; ls -d $LOG_DIR/DEV-1.*-media 2>/dev/null | wc -l)" "0"
check "released: log + report + other ticket kept" "$(ls -d $LOG_DIR/DEV-1.log $LOG_DIR/DEV-1.verify.md $LOG_DIR/DEV-2.verify-media 2>/dev/null | wc -l)" "3"
source <(grep -E '^(RFIX_JQ|REVIEW_JQ|VERIFY_JQ)=' $W; sed -n '/^aimr() {/p' $W)
AIMR='{"issues":[{"key":"A-1","fields":{"labels":["ai-mr"]}},{"key":"A-2","fields":{"labels":["ai-mr","ai-verified"]}},{"key":"A-3","fields":{"labels":["ai-mr","ai-verified","ai-reviewed"]}},{"key":"A-4","fields":{"labels":["ai-mr","ai-review-retry"]}},{"key":"A-5","fields":{"labels":["ai-mr","ai-verify-failed"]}},{"key":"A-6","fields":{"labels":["ai-mr","ai-verified","ai-review-findings"]}}]}'
keys() { jq -r '[.issues[].key] | join(",")' }
check "aimr: all" "$(aimr | keys)" "A-1,A-2,A-3,A-4,A-5,A-6"
check "aimr: rfix" "$(aimr "$RFIX_JQ" | keys)" "A-4"
check "aimr: review" "$(aimr "$REVIEW_JQ" | keys)" "A-2"
check "aimr: verify" "$(aimr "$VERIFY_JQ" | keys)" "A-1"
AIMR=""
check "aimr: failed search" "$(aimr | keys)" ""
source <(sed -n '/^shadow_review() {/,/^}/p' $W)
SELF=/sf/bin/factory-worker REPOS=$T/repos SH=$T/shadow VP=$T/vprompt
mkdir -p $REPOS/r1/.worktrees/DEV-9-x
mr_targets() { echo "r1:1:7" }
conventions() { echo CONV }
shadow_agent() { echo "$3 ${${4#Read /sf/skills/cf-review/}%% and*} conv=${5:-none}" >>$SH; [[ $2 == *.new.md ]] && { echo "VERDICT: minor" >$2; print -r -- "$4" >$VP } || touch $2; echo 1.25 }
shadow_review DEV-9 r1 >/dev/null
check "shadow: lens models + conventions only for bugs/conventions" "$(sort $T/shadow | paste -sd'|' -)" "opus lenses/bugs.md conv=CONV|opus lenses/design.md conv=none|opus lenses/reuse.md conv=none|opus verifier.md conv=none|sonnet lenses/conventions.md conv=CONV|sonnet lenses/spec.md conv=none"
check "shadow: verdict + summed cost logged" "$(tail -1 $LOG_DIR/DEV-9.log)" '  shadow review: VERDICT: minor shadow_cost=$7.50'
check "shadow: verifier gets all five lens reports" "$(grep -o 'lenses=[^ ]*' $T/vprompt | tr ',' '\n' | grep -c '\.md$')" "5"
REVIEW_SHADOW=0 shadow_review DEV-9 r1
check "shadow: off → nothing" "$(wc -l <$T/shadow)" "6"
source <(sed -n '/^blocked_by() {/,/^}/p;/^be_mrs() {/,/^}/p;/^dep_envs() {/,/^}/p' $W)
why() { return 2 }
ENVPROJ=envproj
ISSUE='{"fields":{"labels":["repo-cf-farm-frontend"],"parent":{"key":"DEV-100"},"issuelinks":[
 {"type":{"inward":"is blocked by"},"inwardIssue":{"key":"DEV-1","fields":{"status":{"name":"Review","statusCategory":{"key":"indeterminate"}}}}},
 {"type":{"inward":"is blocked by"},"inwardIssue":{"key":"DEV-2","fields":{"status":{"name":"Review","statusCategory":{"key":"indeterminate"}}}}}]}}'
jira() { print -r -- $ISSUE }
jql() { print -r -- '{"issues":[{"key":"DEV-1","fields":{"labels":[]}},{"key":"DEV-2","fields":{"labels":[]}}]}' }
DYN='[{"name":"dynamic/dev-100-feature"}]'
glab() {
  case $2 in
    *environments*) print -r -- $DYN ;;
    *search=DEV-1\&*) print -r -- '[{"state":"opened","source_branch":"DEV-1-be","references":{"full":"cleverfarm/cleverfarm/agroevidence!1"}}]' ;;
    *) print -r -- '[]' ;;
  esac
}
rm -f $LOG_DIR/DEV-9.blocked-env
check "blocked_by: BE on epic env skipped, other kept" "$(blocked_by DEV-9)" "DEV-2"
check "blocked_by: skipped blocker + env recorded" "$(cat $LOG_DIR/DEV-9.blocked-env)" "DEV-1 dev-100-feature Review"
DYN='[]'
check "blocked_by: no env up → both wait" "$(blocked_by DEV-9)" "DEV-1,DEV-2"
check "blocked_by: env file removed" "$(test -e $LOG_DIR/DEV-9.blocked-env; echo $?)" "1"
DYN='[{"name":"dynamic/dev-100-feature"}]'
ISSUE=${ISSUE/repo-cf-farm-frontend/repo-agroevidence}
check "blocked_by: BE ticket → env ignored" "$(blocked_by DEV-9)" "DEV-1,DEV-2"
ISSUE='{"fields":{"labels":["repo-cf-farm-frontend"],"issuelinks":[]}}'
check "blocked_by: no blocker → not blocked" "$(blocked_by DEV-9; echo $?)" "1"
jira() { return 1 }
check "blocked_by: lookup failed → blocked" "$(blocked_by DEV-9)" "lookup failed"

source <(sed -n '/^USAGE=/,/^usage_now/p' $W)
USAGE=$T/usage.json N=$(date +%s)
workhours() { return 0 }
hr() { echo "$1" >$USAGE; headroom >/dev/null; echo $? }
check "headroom: under pace" "$(hr "{\"five\":10,\"five_reset\":$((N+3600)),\"seven\":20,\"seven_reset\":$((N+4*86400))}")" 0
check "headroom: over weekly pace" "$(hr "{\"five\":10,\"five_reset\":$((N+3600)),\"seven\":70,\"seven_reset\":$((N+4*86400))}")" 1
check "headroom: 5h over day cap" "$(hr "{\"five\":75,\"five_reset\":$((N+3600)),\"seven\":20,\"seven_reset\":$((N+4*86400))}")" 1
check "headroom: 5h window reset" "$(hr "{\"five\":75,\"five_reset\":$((N-60)),\"seven\":20,\"seven_reset\":$((N+4*86400))}")" 0
check "headroom: burn before weekly reset" "$(hr "{\"five\":50,\"five_reset\":$((N+3600)),\"seven\":88,\"seven_reset\":$((N+6*3600))}")" 0
workhours() { return 1 }
check "headroom: 5h night cap" "$(hr "{\"five\":75,\"five_reset\":$((N+3600)),\"seven\":20,\"seven_reset\":$((N+4*86400))}")" 0
rm -f $USAGE
check "headroom: no snapshot" "$(headroom >/dev/null; echo $?)" 1

source <(sed -n '/^autopilot() {/,/^}/p;/^unrunnable() {/,/^}/p' $W)
HOLDOUT=$T/holdout; mkdir -p $HOLDOUT
LABELS=() ACTS=()
has_label() { (( ${LABELS[(Ie)$2]} )) }
relabel() { ACTS+=("relabel $2>$3") }
note() { ACTS+=(note) }
info() { : }
ap() { ACTS=(); autopilot DEV-9; echo "$? ${ACTS[*]}" }
check "autopilot: not a filler" "$(ap)" "1 "
LABELS=(ai-filler)
check "autopilot: no holdout → waits" "$(ap)" "0 note"
print -l '## S1: a' 'Given: DATA: missing farm' >$HOLDOUT/DEV-9.md
check "autopilot: unrunnable → waits" "$(ap)" "0 note"
print -l '## S1: a' 'Given: x' >$HOLDOUT/DEV-9.md
check "autopilot: runnable → ai-fix" "$(ap)" "0 relabel >ai-fix note"
check "autopilot: off switch" "$(FILL_AUTOPILOT=0 ap)" "1 "
exit $fails
