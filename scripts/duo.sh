#!/bin/bash
# iPhone Duo in all its poses. Only Device Hub can move the hinge, so this presses the buttons under the phone in its window.
# duo.sh results udid app samples ["de fr …": only the pictures for the App Store page, in these languages]
OUT=$1; D=$2; APP=$3; CLIPS=$4; ONLY=$5; LOG="$OUT/duo.txt"; ID=com.mustafanabil.sahra
python3 - "$CLIPS" "$HOME/films" $ONLY <<'P'
# The films under English and Arabic names, as StoreTests prepares them.
import os, re, shutil, sys
source, target, *only = sys.argv[1:]
swift = open("SahraUITests/StoreTests.swift", encoding="utf-8").read()
for language, north, harbour in re.findall(r'"([\w-]+)": \("([^"]+)", "([^"]+)", "\w+"\)', swift):
    if language not in only: continue
    folder = f"{target}-{language}"; shutil.rmtree(folder, ignore_errors=True); os.makedirs(folder)
    for name in os.listdir(source):
        if name.startswith(("IMG_", "قهوة")): continue
        if not name.endswith(".srt"): shutil.copy(f"{source}/{name}", f"{folder}/{name}"); continue
        for film, old, new in (("True.North", "You can see the whole sky from here.", north), ("Harbour.Lights", "Leave the light on for me.", harbour)):
            if name.startswith(film) and name.endswith(".en.srt"):
                open(f"{folder}/{name[:-7]}.{language[:2]}.srt", "w", encoding="utf-8").write(open(f"{source}/{name}", encoding="utf-8").read().replace(old, new))
if only: sys.exit()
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
swiftc -O scripts/hub.swift -o $HOME/hub >> "$LOG" 2>&1
press() { perl -e 'alarm 30; exec @ARGV' $HOME/hub click $1 $2 >> "$LOG" 2>&1; sleep 5; }
desk() { screencapture -x "$OUT/shots/desk-$1.png"; }
look() { xcrun simctl io $D screenshot --display=$SCREEN --type=png $HOME/look.png >> "$LOG" 2>&1 && sips -s format jpeg -s formatOptions 92 $HOME/look.png --out "$OUT/shots/duo-$L-$1.jpg" > /dev/null; }
region() { case $1 in ar) echo ar;; de) echo de_DE;; fr) echo fr_FR;; es) echo es_MX;; pt-BR) echo pt_BR;; ru) echo ru_RU;; ja) echo ja_JP;; ko) echo ko_KR;; zh-Hans) echo zh_CN;; *) echo en_US;; esac; }
start() { xcrun simctl terminate $D $ID 2>/dev/null; sleep 1; xcrun simctl launch $D $ID -SahraTemporaryLibrary -SahraStore -SahraSamples "$HOME/films-$L" -AppleLanguages "($L)" -AppleLocale $(region $L) "$@" >> "$LOG" 2>&1; }
play() { local NAME=$1; shift; start -SahraAppearance dark -SahraOpen "$NAME" "$@"; sleep 16; }
xcrun simctl status_bar $D override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install $D "$APP"
open "$(dirname "$(xcode-select -p)")/Applications/DeviceHub.app"; for I in $(seq 30); do sleep 4; perl -e 'alarm 30; exec @ARGV' $HOME/hub dump 2>/dev/null | grep -q AXWindow && break; done; sleep 10; desk start; perl -e 'alarm 60; exec @ARGV' $HOME/hub dump > "$OUT/hub.txt" 2>&1
CLOSED="675 679"; HALF="709 679"; OPEN="743 679"; TURN="638 679"
L=en; SCREEN=primary-1; start -SahraAppearance dark; press $OPEN; sleep 6; desk open; look open-home
press $TURN; desk open-turned; look open-turned-home
press $HALF; desk half-turned; look half-turned-home
press $TURN; desk half-turned-2; look half-turned-2-home
[ -z "$PUBLISH" ] || $PUBLISH "$OUT"
# Nothing on the inner display: the buttons did not work, and the rest would be black pictures.
[ $(stat -f %z "$OUT/shots/duo-en-open-home.jpg") -gt 120000 ] || { echo "the phone stayed closed" >> "$LOG"; exit 1; }
# Turns the open phone until the app lies (wide) or stands (tall). The buttons only turn it further, and nobody knows how it stood before.
turn_to() { local I SIZE; for I in 1 2 3 4; do look probe; SIZE=$(sips -g pixelWidth -g pixelHeight $HOME/look.png | awk '/pixel/{print $2}' | tr '\n' ' '); set -- $1 $SIZE; echo "stands $2 $3" >> "$LOG"; { [ $1 = wide ] && [ $2 -gt $3 ]; } || { [ $1 = tall ] && [ $2 -lt $3 ]; } && break; press $TURN; sleep 3; done; rm -f "$OUT/shots/duo-$L-probe.jpg"; }
if [ -n "$ONLY" ]; then
  # All languages in one pose, then the next pose. POSES says which: table wide tall.
  for POSE in ${POSES:-table wide tall}; do
    L=${ONLY%% *}; [ $POSE = table ] && press $HALF || press $OPEN
    start -SahraAppearance dark; sleep 8; turn_to $([ $POSE = wide ] && echo wide || echo tall)
    for L in $ONLY; do case $POSE in
      table) play True.North -SahraKeepsControls; look half-b-controls;;
      wide) play True.North; look open-a-film; play Harbour.Lights.S01E02; look open-a-film-3; play True.North -SahraKeepsControls; look open-a-controls;;
      tall) play "After Midnight"; look open-b-listening; start -SahraAppearance dark; sleep 12; look open-b-home; start -SahraAppearance light -SahraPlace library; sleep 12; look open-b-library;;
    esac; done; desk $POSE; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
  done
  press $CLOSED; exit 0
fi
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
