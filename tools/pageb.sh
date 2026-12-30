#!/bin/bash
# pageb.sh branch mode [grep]: runs the App Store page workflow from a branch and prints the log
R=repos/mustafanabilios/sahra; gh api -X POST $R/actions/workflows/store.yml/dispatches -f ref=$1 -f "inputs[mode]=$2"; sleep 10
I=$(gh api "$R/actions/workflows/store.yml/runs?per_page=1" --jq '.workflow_runs[0].id')
for i in $(seq ${4:-36}); do S=$(gh api "$R/actions/runs/$I" --jq '"\(.status) \(.conclusion)"'); case "$S" in completed*) break;; esac; sleep 15; done; echo "$I $S"
J=$(gh api $R/actions/runs/$I/jobs --jq '.jobs[0].id'); gh api $R/actions/jobs/$J/logs | sed 's/^[^ ]* //' > /home/claude/work/page.log; grep -E "${3:-✓|warning\]|rror|Names:|^Build |^App:|^Version 1|Traceback|^Screenshots|Refused|still open|PROBE|LIBRARY|REFDATA|IMAGES|NOMINATIONS}" /home/claude/work/page.log | grep -v "Node.js" | cut -c1-${5:-3000}
