#!/bin/bash
# One round of the workbench. Results go to out/, which the workflow publishes on the capture branch.
source scripts/bench.conf
# A machine started for one job says what it wants; otherwise bench.conf decides.
STEPS=${WANT_STEPS:-$STEPS}; DEVICES=${WANT_DEVICES:-$DEVICES}; UNIT=${WANT_UNIT:-$UNIT}
OUT=$1; SPM=$HOME/spm; rm -rf "$OUT"; mkdir -p "$OUT/shots"
# The engine asks for Xcode 27. The older compiler needs more patience with one of its expressions.
FLAGS=(); [[ "$(xcodebuild -version)" == *"Xcode 26"* ]] && FLAGS=('OTHER_SWIFT_FLAGS=$(inherited) -Xfrontend -solver-scope-threshold=100000000 -Xfrontend -solver-memory-threshold=4000000000 -Xfrontend -solver-expression-time-threshold=900')
P="-project Sahra.xcodeproj -scheme Sahra -derivedDataPath $HOME/dd"
udid() { xcrun simctl list devices available -j | python3 -c "import json,sys;d=json.load(sys.stdin)['devices'];print(next(x['udid'] for k in sorted((k for k in d if 'iOS' in k),reverse=True) for x in d[k] if x['name'].startswith(sys.argv[1])))" "$1"; }
# tour name udid [prefix for the pictures]
tour() {
  xcrun simctl boot $2 2>/dev/null; xcrun simctl bootstatus $2 -b > /dev/null 2>&1; xcrun simctl status_bar $2 override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  rm -rf $HOME/ui.xcresult shots-ui; xcodebuild test-without-building $P -destination "id=$2" -only-testing:${UI:-SahraUITests} -parallel-testing-enabled NO -resultBundlePath $HOME/ui.xcresult > $HOME/ui.log 2>&1
  echo "ui $1 $?" >> "$OUT/status.txt"; grep -E "error:|Test Case|TEST " $HOME/ui.log | clean | cut -c1-500 >> "$OUT/ui.txt"
  grep -q "Test Case" $HOME/ui.log || tail -c 6000 $HOME/ui.log >> "$OUT/ui.txt"
  xcrun xcresulttool export attachments --path $HOME/ui.xcresult --output-path shots-ui > /dev/null 2>&1; python3 scripts/collect_shots.py
  for F in shots/*; do cp "$F" "$OUT/shots/$3$(basename "$F")"; done; rm -rf shots shots-ui; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
}
clean() { sed "s#$PWD/##g"; }
for STEP in $STEPS; do echo "$(date -u +%T) $STEP" >> "$OUT/steps.txt"; case $STEP in
core) swift test --package-path Packages/SahraCore > "$OUT/core.txt" 2>&1; echo "core $?" >> "$OUT/status.txt";;
build)
  scripts/prepare_engine.sh > $HOME/engine.log 2>&1 || tail -20 $HOME/engine.log > "$OUT/engine.txt"
  xcodebuild build-for-testing $P -destination "generic/platform=iOS Simulator" -clonedSourcePackagesDirPath $SPM ARCHS=$(uname -m) COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO "${FLAGS[@]}" > $HOME/build.log 2>&1
  R=$?; echo "build $R" >> "$OUT/status.txt"
  { grep -E "error:" $HOME/build.log | grep -v "^ *|" | clean | sort -u | head -150; echo ---; grep -E "$PWD/.*warning:" $HOME/build.log | clean | sort -u | head -80; echo ---; grep -niE "error|fatal|crash|unable|failed" $HOME/build.log | grep -v "^[0-9]*: *\(cd\|/Applications\|builtin\)" | clean | cut -c1-500 | tail -40; echo ---; tail -60 $HOME/build.log | clean | cut -c1-400; } > "$OUT/build.txt"
  grep -nE -A14 "Stack dump|LLVM ERROR|Please submit a bug" $HOME/build.log | clean | cut -c1-700 > "$OUT/crash.txt"
  [ $R = 0 ] || { [ -z "$PUBLISH" ] || $PUBLISH "$OUT"; break; };;
unit)
  D=$(udid "iPhone 17"); xcrun simctl boot $D 2>/dev/null; rm -rf $HOME/unit.xcresult
  xcodebuild test-without-building $P -destination "id=$D" -only-testing:"${UNIT:-SahraTests}" -parallel-testing-enabled NO -resultBundlePath $HOME/unit.xcresult > $HOME/unit.log 2>&1
  echo "unit $?" >> "$OUT/status.txt"; grep -E "✘|✔|NOW\||MATRIX|SUBS\||JUMPS\||RESUME\||Stuck|Test run|error:|rash|TEST |BUG|Fatal" $HOME/unit.log | grep -vE "CoreData|SessionCore|\[demux\]" | clean | cut -c1-900 > "$OUT/unit.txt"; tail -c 200000 $HOME/unit.log > "$OUT/unit-full.txt"; gzip -c $HOME/unit.log > "$OUT/unit-all.gz"
  grep -n -B160 "Restarting after" $HOME/unit.log | grep -vE "CoreData" | clean | cut -c1-500 > "$OUT/before-crash.txt"; sleep 8
  find $HOME/Library/Logs/DiagnosticReports $HOME/Library/Logs/CrashReporter -name "Sahra*" -mmin -20 -exec cp {} "$OUT/" \; 2>/dev/null;;
ui)
  IFS=, read -ra NAMES <<< "$DEVICES"
  for N in "${NAMES[@]}"; do UI=${UI:-SahraUITests/TourTests} tour "$N" "$(udid "$N")"; done;;
store)
  # Pictures for the App Store page.
  IFS=, read -ra NAMES <<< "$DEVICES"
  for N in "${NAMES[@]}"; do UI=${STORE:-SahraUITests/StoreTests} tour "$N" "$(udid "$N")"; done;;
ios18)
  # The oldest system Sahra supports.
  xcrun simctl list runtimes | grep -q "iOS 18" || xcodebuild -downloadPlatform iOS -buildVersion 18.6 > $HOME/platform.log 2>&1 || tail -5 $HOME/platform.log > "$OUT/platform.txt"
  OLD=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print(next((r['identifier'] for r in json.load(sys.stdin)['runtimes'] if r['version'].startswith('18.') and r['isAvailable']),''))")
  xcrun simctl list runtimes > "$OUT/runtimes.txt"
  if [ -n "$OLD" ]; then
    D=$(xcrun simctl list devices available | grep "Older iPhone" | grep -oE "[0-9A-F-]{36}" | head -1); [ -n "$D" ] || D=$(xcrun simctl create "Older iPhone" com.apple.CoreSimulator.SimDeviceType.iPhone-16 $OLD)
    xcrun simctl boot $D 2>/dev/null; xcrun simctl bootstatus $D -b > /dev/null 2>&1; sleep 60
    # First without the test tool, which can fail to start on a new Simulator: does the app open, and does it stay open?
    APP=$(find $HOME -maxdepth 8 -path "*Debug-iphonesimulator/Sahra.app" -type d 2>/dev/null | head -1); CLIPS=$(find $HOME -maxdepth 12 -path "*SahraUITests.xctest/Samples" -type d 2>/dev/null | head -1)
    { echo "app $APP"; echo "samples $CLIPS"; xcrun simctl install $D "$APP"; echo "install $?"
      xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraSamples "$CLIPS" -SahraAppearance dark -AppleLanguages "(ar)"; echo "launch $?"; sleep 60
      xcrun simctl spawn $D launchctl list | grep -i sahra; echo "running $?"; } > "$OUT/plain.txt" 2>&1
    xcrun simctl io $D screenshot --type=jpeg "$OUT/shots/old-plain.jpg" > /dev/null 2>&1; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
    for TRY in 1 2 3; do tour "iOS 18" $D old-; grep -q "Test Case" $HOME/ui.log && break; done
  else echo "ios18 missing" >> "$OUT/status.txt"; fi;;
duo)
  # iPhone Duo has two displays and a hinge, and simctl cannot move the hinge. What does the Simulator offer, and how does the app look on both displays?
  D=$(udid "iPhone Duo"); xcrun simctl boot $D 2>/dev/null; xcrun simctl bootstatus $D -b > /dev/null 2>&1
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1); CLIPS=$(find $HOME/dd -path "*SahraUITests.xctest/Samples" -type d | head -1)
  { xcodebuild -version; xcrun simctl list devices available; grep -oE "SDK_2[67][0-9]*" $HOME/build.log | sort | uniq -c; ls -d /Applications/Xcode*; xcrun simctl io $D enumerate; xcrun simctl io 2>&1 | head -60; ls "$(xcode-select -p)/Applications"; plutil -p "$APP/Info.plist" | grep -E "SDK|DTX|Platform"; } > "$OUT/duo.txt" 2>&1
  xcrun simctl install $D "$APP"
  look() { for V in primary primary-1; do xcrun simctl io $D screenshot --display=$V --type=jpeg "$OUT/shots/duo-$1-$V.jpg" >> "$OUT/duo.txt" 2>&1; done; }
  start() { xcrun simctl terminate $D com.mustafanabil.sahra 2>/dev/null; xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraSamples "$CLIPS" "$@" >> "$OUT/duo.txt" 2>&1; sleep 25; }
  start -SahraAppearance dark; look home; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
  X=$(dirname "$(dirname "$(xcode-select -p)")"); find "$X" /Applications /System/Applications -maxdepth 7 \( -iname "*Device*Hub*" -o -iname "Simulator*.app" \) >> "$OUT/duo.txt" 2>/dev/null
  HUB=$(find "$X" -maxdepth 7 -iname "*Device*Hub*.app" | head -1); { [ -n "$HUB" ] && open "$HUB" || open -a "Device Hub" || open -a Simulator; } 2>> "$OUT/duo.txt"; sleep 25
  screencapture -x "$OUT/shots/duo-desk.png" 2>> "$OUT/duo.txt"
  perl -e 'alarm 30; exec @ARGV' osascript -e 'tell application "System Events" to get name of every process whose background only is false' >> "$OUT/duo.txt" 2>&1
  for P2 in "Device Hub" DeviceHub Simulator; do perl -e 'alarm 90; exec @ARGV' osascript -e "tell application \"System Events\" to tell process \"$P2\"
    set frontmost to true
    set answer to {}
    repeat with e in (entire contents of window 1)
      try
        set end of answer to ((role of e) & \" | \" & (description of e) & \" | \" & (value of attribute \"AXIdentifier\" of e) & \" | \" & (help of e))
      end try
    end repeat
    set AppleScript's text item delimiters to linefeed
    return (answer as text) & linefeed & (name of every menu item of every menu of every menu bar item of menu bar 1 as text)
  end tell" >> "$OUT/duo.txt" 2>&1; done;;
load)
  # How busy is the app while nobody touches it? A screen at rest should cost next to nothing.
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1); CLIPS=$(find $HOME/dd -path "*SahraUITests.xctest/Samples" -type d | head -1)
  IFS=, read -ra NAMES <<< "$DEVICES"
  for N in "${NAMES[@]}"; do D=$(udid "$N"); T=${N// /-}; xcrun simctl boot $D 2>/dev/null; xcrun simctl bootstatus $D -b > /dev/null 2>&1; xcrun simctl install $D "$APP"
    for LOOK in dark light large; do
      EXTRA=(-SahraAppearance $LOOK); [ $LOOK = large ] && EXTRA=(-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityL)
      xcrun simctl terminate $D com.mustafanabil.sahra 2>/dev/null; PID=$(xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraSamples "$CLIPS" "${EXTRA[@]}" | grep -oE "[0-9]+$"); sleep 60
      for I in 1 2 3; do echo "$N $LOOK cpu $(ps -o %cpu= -p $PID)" >> "$OUT/load.txt"; sleep 2; done
      sample $PID 4 -file "$OUT/sample-$T-$LOOK.txt" > /dev/null 2>&1; xcrun simctl io $D screenshot --type=jpeg "$OUT/shots/load-$T-$LOOK.jpg" > /dev/null 2>&1
    done; xcrun simctl shutdown $D; done;;
device)
  rm -rf $HOME/Sahra.xcarchive; scripts/archive.sh $HOME/Sahra.xcarchive CODE_SIGNING_ALLOWED=NO > "$OUT/device.txt" 2>&1
  echo "device $?" >> "$OUT/status.txt"; A=$HOME/Sahra.xcarchive/Products/Applications/Sahra.app
  { du -sh $A; ls $A $A/Frameworks; du -sh $A/Frameworks/*; lipo -info $A/Sahra; for F in $A/Frameworks/*.framework; do echo "$(basename $F) $(plutil -extract MinimumOSVersion raw $F/Info.plist) $(plutil -extract CFBundleIdentifier raw $F/Info.plist)"; done; plutil -p $A/Info.plist | head -90; ls $HOME/Sahra.xcarchive/dSYMs; } >> "$OUT/device.txt" 2>&1;;
esac; cp Sahra.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved "$OUT/" 2>/dev/null; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"; done
cp Sahra.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved "$OUT/" 2>/dev/null
cat "$OUT/status.txt"
