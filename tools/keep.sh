#!/bin/bash
# Asks again whenever GitHub had no Mac with Xcode 27 free. Ends when both are done.
R=repos/mustafanabilios/sahra; T=52736924809; D=
again() { gh api -X POST $R/actions/workflows/$1/dispatches -f ref=main "${@:2}"; sleep 12; gh api "$R/actions/workflows/$1/runs?per_page=1" --jq '.workflow_runs[0].id'; }
short() { gh api $R/actions/runs/$1/jobs --jq '.jobs[0].steps|length' 2>/dev/null; }
D=$(again bench.yml -f "inputs[name]=lang-duo" -f "inputs[runner]=xcode-27"); echo "$(date -u +%T) duo asked $D"
for i in $(seq 200); do
  if [ -n "$T" ]; then S=$(gh api $R/actions/runs/$T --jq '"\(.status) \(.conclusion)"'); case "$S" in "completed success") echo "$(date -u +%T) TestFlight $T success"; T=;; "completed failure") if [ "$(short $T)" = 0 ]; then T=$(again testflight.yml -f "inputs[runner]=xcode-27"); echo "$(date -u +%T) TestFlight again $T"; else echo "$(date -u +%T) TestFlight $T FAILED"; T=; fi;; esac; fi
  if [ -n "$D" ]; then S=$(gh api $R/actions/runs/$D --jq '"\(.status) \(.conclusion)"'); case "$S" in "in_progress null") [ "$(short $D)" -gt 3 ] && { echo "$(date -u +%T) duo $D runs"; D=; };; "completed failure") if [ "$(short $D)" = 0 ]; then D=$(again bench.yml -f "inputs[name]=lang-duo" -f "inputs[runner]=xcode-27"); echo "$(date -u +%T) duo again $D"; else echo "$(date -u +%T) duo $D FAILED"; D=; fi;; esac; fi
  [ -z "$T$D" ] && break; sleep 40
done; echo done
