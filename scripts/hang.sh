#!/bin/bash
# While a test runs: looks at the app every few seconds and keeps the call graph whenever its main thread does not come to rest. hang.sh folder
OUT=$1; N=0
while [ $N -lt 14 ]; do
  PID=$(pgrep -x Sahra | tail -1); [ -n "$PID" ] || { sleep 1; continue; }
  perl -e 'alarm 30; exec @ARGV' sample $PID 2 5 -file $HOME/look.txt > /dev/null 2>&1 || { sleep 1; continue; }
  BUSY=$(python3 - $HOME/look.txt <<'P'
import re, sys
text = open(sys.argv[1], errors="replace").read(); graph = text[text.find("Call graph:"):]
first = re.search(r"\n {4}(\d+) Thread_[^\n]*", graph)
if not first: print(0); raise SystemExit
rest = graph[first.end():]; end = re.search(r"\n {4}\d+ Thread_", rest); rest = rest[:end.start()] if end else rest
total = int(first[1]); idle = sum(int(x) for x in re.findall(r"(\d+) mach_msg2_trap", rest)); print(100 * (total - idle) // max(total, 1))
P
)
  echo "$(date -u +%T) $PID $BUSY%" >> "$OUT/hang.txt"
  [ "${BUSY:-0}" -ge 85 ] && { N=$((N + 1)); head -c 400000 $HOME/look.txt > "$OUT/hang-$N.txt"; }
  sleep 2
done
