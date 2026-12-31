#!/bin/bash
# Barq inside Merula against the standalone Barq, against another Merula, against Barq for Android's own engine and against a browser.
# Everything runs in simulators on one Mac.
#   interop.sh <scenario> <Sahra.app> <Barq.app> <barq checkout>
# merula-to-merula | barq-to-merula | merula-to-barq   rounds of files, leaving the receiver in between
# film      a film from the library, with its subtitles, to the standalone Barq
# android   pairing, sending and receiving with the Android engine (Java)
# web       the page for browsers: page, film out, film in
set -uo pipefail
SCENARIO="$1"; MERULA="$2"; BARQ="$3"; SRC="$4"
MID=com.mustafanabil.sahra; BID=com.mustafanabil.barq
W="$(mktemp -d)"; FAILS=0; T0=$(date +%s)
FILM="The Night Bus (2025) 1080p.mp4"; BASE="${FILM%.*}"
say() { echo "[$(( $(date +%s) - T0 )) s] $*"; }
# simctl sometimes never returns on a busy machine.
sim() { perl -e 'alarm shift; exec @ARGV' 150 xcrun simctl "$@"; }
ok() { echo "OK $*"; }
bad() { echo "FAILED $*"; FAILS=$((FAILS + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
put() { # device, app
  for try in 1 2 3 4 5; do perl -e 'alarm shift; exec @ARGV' 400 xcrun simctl install "$1" "$2" && return 0; echo "install: try $try did not finish"; sleep 10; done
  bad "could not install $(basename "$2")"; return 1
}
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;r=[x for x in json.load(sys.stdin)['runtimes'] if x['platform']=='iOS' and x['isAvailable']];print(sorted(r,key=lambda x:[int(p) for p in x['version'].split('.')])[-1]['identifier'])")
# A small screen: these machines draw without a graphics chip.
DTYPE=$(xcrun simctl list devicetypes -j | python3 -c "import json,sys;d=[x['identifier'] for x in json.load(sys.stdin)['devicetypes'] if x['name'].startswith(('iPhone SE (3', 'iPhone 16e', 'iPhone 17e'))];print(d[0])")
phone() { # name → a fresh simulator, prints its id
  local id; id=$(xcrun simctl create "$1" "$DTYPE" "$RUNTIME"); xcrun simctl boot "$id"; perl -e 'alarm shift; exec @ARGV' 600 xcrun simctl bootstatus "$id" -b >/dev/null
  for _ in $(seq 12); do [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt 40 ] && break; sleep 10; done
  echo "$id"
}
home() { xcrun simctl get_app_container "$1" "$2" data; }
pid() { xcrun simctl spawn "$1" launchctl list 2>/dev/null | awk -v id="UIKitApplication:$2" 'index($0,id){print $1; exit}'; }
ports() { lsof -nP -a -p "$(pid "$1" "$2")" -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -u; }
run() { # device, bundle id, arguments…
  local d="$1" id="$2"; shift 2; sim terminate "$d" "$id" >/dev/null 2>&1
  if [ "$id" = "$MID" ]; then sim launch "$d" "$id" -SahraTemporaryLibrary -AppleLanguages "(en)" "$@" >/dev/null; else sim launch "$d" "$id" "$@" >/dev/null; fi
}
waitfor() { for _ in $(seq "$3"); do grep -q "$2" "$1" 2>/dev/null && return 0; sleep 1; done; return 1; } # file, text, seconds
begin() { # device, id, role: starts Barq's own two-phone test and waits until it is ready
  local docs; docs="$(home "$1" "$2")/Documents"
  for try in 1 2 3 4; do run "$1" "$2" -auto "$3"; waitfor "$docs/auto.log" ready 90 && return 0; echo "$3: try $try"; done
  bad "$3 never started"; return 1
}
probe_log() { echo "$(home "$P" $MID)/Documents/probe.log"; }
probe() { # scenario, arguments…
  rm -f "$(probe_log)"; local name="$1"; shift
  for try in 1 2 3 4; do run "$P" $MID -SahraBarqProbe "$name" "$@"; waitfor "$(probe_log)" "opened on" 90 && return 0; echo "try $try: no sign of the app"; done
  bad "the app never started"; return 1
}
finish_probe() {
  if waitfor "$(probe_log)" CLOSED "${1:-200}"; then local open; open="$(ports "$P" $MID | tr '\n' ' ')"; check "closed: no port is open (found: ${open:-none})" "[ -z \"$open\" ]"; fi
  waitfor "$(probe_log)" "^END" 90 || bad "the probe did not finish"
  sed "s/^/  /" "$(probe_log)"; FAILS=$((FAILS + $(grep -c "^FAILED" "$(probe_log)" || true)))
}
stock() { # puts a film with two subtitles into Merula's folder, and something into the Inbox that Barq must not touch
  D="$(home "$P" $MID)/Documents"; mkdir -p "$D/Inbox"
  cp "$(dirname "$0")/../../SahraUITests/Samples/$(ls "$(dirname "$0")/../../SahraUITests/Samples" | grep -iE '\.mp4$' | head -1)" "$D/$FILM"
  # Long enough to be more than one breath of the network.
  dd if=/dev/zero bs=1048576 count=60 >> "$D/$FILM" 2>/dev/null
  printf '1\n00:00:01,000 --> 00:00:04,000\nاترك الضوء مضاءً\n' > "$D/$BASE.ar.srt"; printf '1\n00:00:01,000 --> 00:00:04,000\nLeave the light on\n' > "$D/$BASE.en.srt"
  echo keep > "$D/Inbox/keep.txt"; cp -R "$D" "$W/before"
}
untouched() { for F in "$FILM" "$BASE.ar.srt" "$BASE.en.srt" Inbox/keep.txt; do check "still there: $F" "cmp '$D/$F' '$W/before/$F'"; done; }

two_phones() { # sender app, sender id, receiver app, receiver id
  local R S RD SD FIRST="" ROUNDS=4
  R=$(phone receiver); S=$(phone sender); put "$R" "$3"; put "$S" "$1"
  clang -o "$W/reclaim" "$SRC/interop/c/reclaim.c" 2>/dev/null
  say "phones are up"
  begin "$R" "$4" receive || return
  dns-sd -B _barq._tcp local > "$W/bonjour" 2>&1 & local B=$!; sleep 8; kill $B; wait $B 2>/dev/null
  check "it announces itself as _barq._tcp" "grep -q 'Add.*_barq._tcp.*Barq-' '$W/bonjour'"
  begin "$S" "$2" send || return
  RD="$(home "$R" "$4")/Documents"; SD="$(home "$S" "$2")/Documents"
  for round in $(seq $ROUNDS); do
    local RP PORT; RP=$(pid "$R" "$4"); PORT=$(ports "$R" "$4" | grep -x 47810 || ports "$R" "$4" | head -1)
    say "round $round: the receiver listens on ${PORT:-nothing}"
    [ "$round" = 1 ] && check "it listens on Barq's fixed port 47810" "[ \"$PORT\" = 47810 ]"
    FIRST="${FIRST:-$PORT}"; echo "$FIRST" > "$SD/go.tmp"; mv "$SD/go.tmp" "$SD/go$round"
    waitfor "$SD/auto.log" "round $round " 130
    if [ "$round" -ne "$ROUNDS" ]; then
      # Leave for another app and come back. `reclaim` closes the sockets the way iOS does to an app that was away for a while.
      sim launch "$R" com.apple.Preferences >/dev/null; sleep 1
      [ -n "$RP" ] && [ -x "$W/reclaim" ] && sudo -n "$W/reclaim" "$RP"
      sleep $((round * 4)); sim launch "$R" "$4" >/dev/null; sleep 2
    fi
  done
  sed 's/^/  sender: /' "$SD/auto.log"; sed 's/^/  receiver: /' "$RD/auto.log"
  check "$ROUNDS of $ROUNDS sends arrived" "[ $(grep -c ' OK ' "$SD/auto.log") = $ROUNDS ]"
  python3 - "$RD/Received" $ROUNDS <<'PY' || FAILS=$((FAILS + 1))
import pathlib, sys
folder, rounds, wrong = pathlib.Path(sys.argv[1]), int(sys.argv[2]), 0
for r in range(1, rounds + 1):
    for i, size in enumerate([30_000_000, 1_200_000, 0, 77]):
        f = folder / f"report {r}-{i}.pdf"
        if not f.exists() or f.read_bytes() != bytes([r & 255]) * size:
            wrong += 1; print("FAILED wrong or missing:", f.name)
print("OK every file is byte for byte the same" if not wrong else "FAILED files differ")
sys.exit(1 if wrong else 0)
PY
}

case "$SCENARIO" in
merula-to-merula) two_phones "$MERULA" $MID "$MERULA" $MID;;
barq-to-merula) two_phones "$BARQ" $BID "$MERULA" $MID;;
merula-to-barq) two_phones "$MERULA" $MID "$BARQ" $BID;;
film)
  P=$(phone merula); R=$(phone receiver); put "$P" "$MERULA"; put "$R" "$BARQ"; stock
  begin "$R" $BID receive; RD="$(home "$R" $BID)/Documents/Received"
  PORT=$(ports "$R" $BID | head -1); probe send -barqPort "${PORT:-1}" && finish_probe
  ls -la "$RD"
  for F in "$FILM" "$BASE.ar.srt" "$BASE.en.srt"; do check "arrived identical: $F" "cmp '$RD/$F' '$W/before/$F'"; done
  untouched;;
android)
  P=$(phone merula); put "$P" "$MERULA"; stock; mkdir -p "$W/classes" "$W/back"
  cp "$D/$FILM" "$W/back/Second Orbit (2024).mp4"; dd if=/dev/urandom bs=1048576 count=5 >> "$W/back/Second Orbit (2024).mp4" 2>/dev/null
  printf '1\n00:00:01,000 --> 00:00:04,000\nمدار\n' > "$W/back/Second Orbit (2024).ar.srt"
  # The same film once more: the library must not end up with two of them.
  cp "$D/$FILM" "$W/back/copy of the bus.mp4"
  export LC_ALL=en_US.UTF-8
  javac -d "$W/classes" "$SRC"/android/app/src/main/java/com/mustafanabil/barq/engine/*.java $(find "$SRC/interop/java" -name '*.java')
  java -Dsun.jnu.encoding=UTF-8 -Dfile.encoding=UTF-8 -cp "$W/classes" Peer serve 47811 "$W/got" "$W/back" > "$W/java.log" 2>&1 & sleep 2
  probe android -barqCode "barq://l?s=&p=&a=127.0.0.1&o=47811&k=interop-token&n=Android"
  mkdir -p pictures; waitfor "$(probe_log)" LOOK 240 && sleep 4 && sim io "$P" screenshot --type=jpeg pictures/arrived.jpg >/dev/null 2>&1
  finish_probe 60; sleep 6; sim io "$P" screenshot --type=jpeg pictures/watching.jpg >/dev/null 2>&1
  cat "$W/java.log"; ls -laR "$D"
  check "the Android got the film identical" "cmp '$W/got/$FILM' '$W/before/$FILM'"
  check "its film is in Merula's folder" "cmp '$D/Received/Second Orbit (2024).mp4' '$W/back/Second Orbit (2024).mp4'"
  check "with its subtitle" "cmp '$D/Received/Second Orbit (2024).ar.srt' '$W/back/Second Orbit (2024).ar.srt'"
  check "and in the library" "grep -q '^library: Second Orbit (2024).mp4\$' '$(probe_log)'"
  check "the film it already had is not there twice" "[ ! -e '$D/Received/copy of the bus.mp4' ]"
  untouched;;
web)
  P=$(phone merula); put "$P" "$MERULA"; stock
  cp "$D/$FILM" "$W/up.mov"; dd if=/dev/urandom bs=1048576 count=4 >> "$W/up.mov" 2>/dev/null
  probe web || exit 1
  waitfor "$(probe_log)" "URL http" 90; U=$(awk '/^URL/{print $2}' "$(probe_log)")
  KEY="${U##*k=}"; HOST="http://127.0.0.1:$(echo "$U" | sed -E 's#.*:([0-9]+)/.*#\1#')"; Q="k=$KEY&c=ci"; echo "page: $U"
  curl -s "$HOST/?k=$KEY" > "$W/page.html"; check "the page opens" "grep -q '<title>Barq</title>' '$W/page.html'"
  check "a wrong key gets nothing" "[ \"$(curl -s -o /dev/null -w '%{http_code}' "$HOST/api/state?k=wrong&c=ci")\" = 403 ]"
  curl -s "$HOST/api/state?$Q" >/dev/null; waitfor "$(probe_log)" "allowed the browser" 60; sleep 1
  curl -s "$HOST/api/state?$Q" > "$W/state.json"
  ID=$(python3 -c "import json,sys;print(next(f['id'] for f in json.load(open(sys.argv[1]))['files'] if f['name'].endswith('.mp4')))" "$W/state.json")
  curl -s -o "$W/dl" "$HOST/api/file/$ID?$Q"; check "the film on the computer is identical" "cmp '$W/dl' '$W/before/$FILM'"
  SIZE=$(stat -f %z "$W/up.mov")
  UP=$(curl -s -X POST "$HOST/api/upload?$Q" -d "{\"files\":[{\"name\":\"From my computer.mov\",\"size\":$SIZE}]}" | python3 -c "import json,sys;print(json.load(sys.stdin)['ids'][0])")
  curl -s -X PUT -H 'Expect:' -o /dev/null -T "$W/up.mov" "$HOST/api/upload/$UP?$Q&offset=0"; curl -s -X POST "$HOST/api/upload/$UP/done?$Q" >/dev/null
  finish_probe 120
  check "a film from the computer is in Merula's folder" "cmp '$D/Received/From my computer.mov' '$W/up.mov'"
  check "and in the library" "grep -q '^library: From my computer.mov\$' '$(probe_log)'"
  check "the server is gone" "! curl -s -m 3 '$HOST/?k=$KEY' >/dev/null"
  untouched;;
*) echo "unknown scenario"; exit 2;;
esac
for f in $(ls -t ~/Library/Logs/DiagnosticReports/{Sahra,Barq}*.ips 2>/dev/null | head -2); do bad "crash $f"; head -c 6000 "$f"; done
echo "load: $(uptime)"
if [ "$FAILS" = 0 ]; then echo "===== $SCENARIO PASSED"; else echo "===== $SCENARIO: $FAILS problem(s)"; exit 1; fi
