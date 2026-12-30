#!/bin/bash
# peek.sh name: whatever results capture-name holds now
cd /home/claude/sahra; N=$1; B=capture-$N; [ "$N" = first ] && B=capture
git fetch -q origin +$B:refs/remotes/origin/$B 2>/dev/null || { echo "$N: nothing"; exit; }
D=/home/claude/work/r/$N; rm -rf $D; H=/home/claude/work/all/$N-$(git rev-parse --short origin/$B); [ -d $H ] || { mkdir -p $H; git archive origin/$B | tar x -C $H; }; mkdir -p $D; git archive origin/$B | tar x -C $D; echo "$N $(cut -c1-7 $D/commit.txt) $(git log -1 --format=%cd --date=format:%T origin/$B): $(tr '\n' ';' < $D/status.txt 2>/dev/null) | $(tr '\n' ';' < $D/steps.txt 2>/dev/null)"
