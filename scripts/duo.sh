#!/bin/bash
# iPhone Duo in all its poses. Only Device Hub can move the hinge, so this presses the buttons under the phone in its window.
# duo.sh results udid app samples
OUT=$1; D=$2; APP=$3; CLIPS=$4; LOG="$OUT/duo.txt"; ID=com.mustafanabil.sahra
python3 - "$CLIPS" "$HOME/films" <<'P'
# The films under English and Arabic names, as StoreTests prepares them.
import os, re, shutil, sys
source, target = sys.argv[1:]
names = dict(re.findall(r'"([^"]+)": "([^"]*[\u0600-\u06ff][^"]*)"', open("SahraUITests/StoreTests.swift", encoding="utf-8").read()))
for language in ("en", "ar"):
    folder = f"{target}-{language}"; shutil.rmtree(folder, ignore_errors=True); os.makedirs(folder)
    for name in os.listdir(source):
        if name.startswith("IMG_") or (name.endswith(".srt") and not name.endswith(f".{language}.srt")): continue
        new = name
        if language == "ar":
            for old, arabic in names.items():
                if name.startswith(old): new = arabic + name[len(old):]; break
        shutil.copy(f"{source}/{name}", f"{folder}/{new}")
P
press() { perl -e 'alarm 30; exec @ARGV' osascript -e 'tell application "DeviceHub" to activate' -e 'delay 0.5' -e "tell application \"System Events\" to click at {$1, $2}" >> "$LOG" 2>&1; sleep 5; }
desk() { screencapture -x "$OUT/shots/desk-$1.png"; }
look() { xcrun simctl io $D screenshot --display=$SCREEN --type=png $HOME/look.png >> "$LOG" 2>&1 && sips -s format jpeg -s formatOptions 92 $HOME/look.png --out "$OUT/shots/duo-$L-$1.jpg" > /dev/null; }
start() { xcrun simctl terminate $D $ID 2>/dev/null; sleep 1; xcrun simctl launch $D $ID -SahraTemporaryLibrary -SahraStore -SahraSamples "$HOME/films-$L" -AppleLanguages "($L)" -AppleLocale $([ $L = ar ] && echo ar || echo en_US) "$@" >> "$LOG" 2>&1; }
play() { local NAME=$1; shift; start -SahraAppearance dark -SahraOpen "$NAME" "$@"; sleep 16; }
xcrun simctl status_bar $D override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install $D "$APP"
open "$(dirname "$(xcode-select -p)")/Applications/DeviceHub.app"; for I in $(seq 30); do sleep 4; osascript -e 'tell application "System Events" to count windows of process "DeviceHub"' 2>/dev/null | grep -q "^[1-9]" && break; done; sleep 10; desk start
CLOSED="675 679"; HALF="709 679"; OPEN="743 679"; TURN="638 679"
L=en; SCREEN=primary-1; start -SahraAppearance dark; press $OPEN; sleep 6; desk open; look open-home
press $TURN; desk open-turned; look open-turned-home
press $HALF; desk half-turned; look half-turned-home
press $TURN; desk half-turned-2; look half-turned-2-home
[ -z "$PUBLISH" ] || $PUBLISH "$OUT"
[ "$1" = try ] && exit
for L in en ar; do
  [ $L = en ] && { NORTH="True.North"; HARBOUR="Harbour.Lights.S01E02"; SONG="After Midnight"; } || { NORTH="أقصى الشمال"; HARBOUR="أضواء الميناء S01E02"; SONG="بعد منتصف الليل"; }
  # Two turns in each pose: once with the fold across, once upright.
  for POSE in half open; do
    [ $POSE = half ] && press $HALF || press $OPEN
    for SIDE in a b; do
      play "$NORTH" -SahraKeepsControls; look $POSE-$SIDE-controls; desk $L-$POSE-$SIDE
      play "$NORTH"; look $POSE-$SIDE-film
      play "$SONG"; look $POSE-$SIDE-listening
      if [ $POSE = open ]; then
        play "$HARBOUR"; look $POSE-$SIDE-film-3
        start -SahraAppearance dark; sleep 12; look $POSE-$SIDE-home
        start -SahraAppearance light -SahraPlace library; sleep 12; look $POSE-$SIDE-library
      fi
      xcrun simctl terminate $D $ID; xcrun simctl launch $D $ID -SahraTemporaryLibrary -SahraIntroduction -AppleLanguages "($L)" >> "$LOG" 2>&1; sleep 9; look $POSE-$SIDE-welcome
      press $TURN
    done
    [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
  done
done
press $CLOSED
