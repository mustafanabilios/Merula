#!/bin/bash
# One round of the workbench. Results go to out/, which the workflow publishes on the capture branch.
source scripts/bench.conf
# A machine started for one job says what it wants; otherwise bench.conf decides.
STEPS=${WANT_STEPS:-$STEPS}; DEVICES=${WANT_DEVICES:-$DEVICES}; UNIT=${WANT_UNIT:-$UNIT}
export TEST_RUNNER_LANGUAGES=$LANGUAGES
OUT=$1; SPM=$HOME/spm; rm -rf "$OUT"; mkdir -p "$OUT/shots"
# The engine asks for Xcode 27. The older compiler needs more patience with one of its expressions.
FLAGS=(); [[ "$(xcodebuild -version)" == *"Xcode 26"* ]] && FLAGS=('OTHER_SWIFT_FLAGS=$(inherited) -Xfrontend -solver-scope-threshold=100000000 -Xfrontend -solver-memory-threshold=4000000000 -Xfrontend -solver-expression-time-threshold=900')
P="-project Sahra.xcodeproj -scheme Sahra -derivedDataPath $HOME/dd"
udid() { xcrun simctl list devices available -j | python3 -c "import json,sys;d=json.load(sys.stdin)['devices'];n=sys.argv[1];a=[x for k in sorted((k for k in d if 'iOS' in k),reverse=True) for x in d[k]];print(next((x for x in a if x['name']==n),None or next((x for x in a if x['name'].startswith(n)),{'udid':''}))['udid'])" "$1"; }
# tour name udid [prefix for the pictures]
tour() {
  # Two Simulators at once are too much for these machines.
  [ "$KEEP" = yes ] || xcrun simctl shutdown all 2>/dev/null
  xcrun simctl boot $2 2>/dev/null; xcrun simctl bootstatus $2 -b > /dev/null 2>&1; xcrun simctl status_bar $2 override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  # A film left behind by the last round would show up in the library.
  xcrun simctl uninstall $2 com.mustafanabil.sahra 2>/dev/null
  rm -rf $HOME/ui.xcresult shots-ui; xcodebuild test-without-building $P -destination "id=$2" $(for T in ${UI:-SahraUITests}; do echo "-only-testing:$T"; done) -parallel-testing-enabled NO -resultBundlePath $HOME/ui.xcresult > $HOME/ui.log 2>&1
  echo "ui $1 $?" >> "$OUT/status.txt"; grep -E "error:|Test Case|TEST " $HOME/ui.log | clean | cut -c1-500 >> "$OUT/ui.txt"
  grep -q "Test Case" $HOME/ui.log || tail -c 6000 $HOME/ui.log >> "$OUT/ui.txt"
  xcrun xcresulttool export attachments --path $HOME/ui.xcresult --output-path shots-ui > /dev/null 2>&1; python3 scripts/collect_shots.py
  find $HOME/Library/Logs/DiagnosticReports $HOME/Library/Logs/CrashReporter -name "Sahra*" -mmin -90 -exec cp {} "$OUT/" \; 2>/dev/null
  for F in shots/*; do cp "$F" "$OUT/shots/$3$(basename "$F")"; done; rm -rf shots shots-ui; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
}
within() { local T=$1; shift; perl -e 'alarm shift; exec @ARGV' $T "$@"; }
clean() { sed "s#$PWD/##g"; }
# A step can be called off while a round runs: a line like SKIP="fast:load" in bench.conf.
called_off() { git fetch -q origin "${REF:-main}" 2>/dev/null; git show FETCH_HEAD:scripts/bench.conf 2>/dev/null | grep "^SKIP=" | grep -q "${BRANCH#capture-}:$1"; }
for STEP in $STEPS; do called_off $STEP && { echo "$(date -u +%T) $STEP called off" >> "$OUT/steps.txt"; continue; }; echo "$(date -u +%T) $STEP" >> "$OUT/steps.txt"; case $STEP in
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
  for N in "${NAMES[@]}"; do UI="${STORE:-SahraUITests/StoreTests}" tour "$N" "$(udid "$N")"; done;;
languages)
  # The same pictures in each language, one at a time, so that a bad moment costs only one of them.
  IFS=, read -ra NAMES <<< "$DEVICES"; UI=SahraUITests/StoreTests/testABeginning; tour "${NAMES[0]}" "$(udid "${NAMES[0]}")"
  KEEP=yes; for L in $LANGUAGES; do export TEST_RUNNER_LANGUAGES=$L; UI="$(for K in ${PICTURES:-1 2 3 4 5 6}; do echo SahraUITests/StoreTests/testPicture$K; done) ${WORDS:+SahraUITests/StoreTests/testWords}"; tour "${NAMES[0]}" "$(udid "${NAMES[0]}")"; echo "$(date -u +%T) $L" >> "$OUT/steps.txt"; done; KEEP=;;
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
  D=$(udid "iPhone Duo"); xcrun simctl boot $D 2>/dev/null; xcrun simctl bootstatus $D -b > /dev/null 2>&1
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1); CLIPS=$(find $HOME/dd -path "*SahraUITests.xctest/Samples" -type d | head -1)
  { xcodebuild -version; grep -oE "SDK_2[67][0-9]*" $HOME/build.log | sort | uniq -c; } > "$OUT/duo.txt" 2>&1
  scripts/duo.sh "$OUT" $D "$APP" "$CLIPS"; echo "duo $?" >> "$OUT/status.txt";;
duolang)
  D=$(udid "iPhone Duo"); xcrun simctl boot $D 2>/dev/null; xcrun simctl bootstatus $D -b > /dev/null 2>&1
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1); CLIPS=$(find $HOME/dd -path "*SahraUITests.xctest/Samples" -type d | head -1)
  scripts/duo.sh "$OUT" $D "$APP" "$CLIPS" "$LANGUAGES"; echo "duolang $?" >> "$OUT/status.txt";;
load)
  # How busy is the app while nobody touches it? A screen at rest should cost next to nothing.
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1); CLIPS=$(find $HOME/dd -path "*SahraUITests.xctest/Samples" -type d | head -1)
  IFS=, read -ra NAMES <<< "$DEVICES"
  for N in "${NAMES[@]}"; do D=$(udid "$N"); T=${N// /-}; within 420 xcrun simctl bootstatus $D -b > /dev/null 2>&1; echo "$N up $(date -u +%T)" >> "$OUT/load.txt"; within 240 xcrun simctl install $D "$APP"
    for LOOK in dark light large; do
      EXTRA=(-SahraAppearance $LOOK); [ $LOOK = large ] && EXTRA=(-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityL)
      xcrun simctl terminate $D com.mustafanabil.sahra 2>/dev/null; PID=$(within 240 xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraSamples "$CLIPS" "${EXTRA[@]}" | grep -oE "[0-9]+$"); sleep 60
      for I in 1 2 3; do echo "$N $LOOK cpu $(ps -o %cpu= -p $PID)" >> "$OUT/load.txt"; sleep 2; done
      within 40 sample $PID 4 -file "$OUT/sample-$T-$LOOK.txt" > /dev/null 2>&1; xcrun simctl io $D screenshot --type=jpeg "$OUT/shots/load-$T-$LOOK.jpg" > /dev/null 2>&1; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
    done; within 60 xcrun simctl shutdown $D; done;;
hang)
  # The test tool sometimes waits in vain for an answer from the app. Is the app stuck, or is the machine slow?
  IFS=, read -ra NAMES <<< "$DEVICES"; xcrun simctl shutdown all 2>/dev/null; D=$(udid "${NAMES[0]}"); within 420 xcrun simctl bootstatus $D -b > /dev/null 2>&1
  scripts/hang.sh "$OUT" & WATCH=$!
  xcodebuild test-without-building $P -destination "id=$D" $(for T in ${HANG:-SahraUITests/TourTests/testLargeText SahraUITests/TourTests/testArabic}; do echo "-only-testing:$T"; done) -parallel-testing-enabled NO -test-iterations ${TIMES:-7} -resultBundlePath $HOME/hang.xcresult > $HOME/hang.log 2>&1
  echo "hang $?" >> "$OUT/status.txt"; kill $WATCH 2>/dev/null; rm -rf $HOME/hang.xcresult; grep -E "error:|Test Case|TEST " $HOME/hang.log | clean | cut -c1-400 > "$OUT/hang-tests.txt"; { sysctl -n hw.memsize; vm_stat; uptime; } >> "$OUT/hang-tests.txt";;
stall)
  # Does anything hold up the main thread while the app starts and fills its library? Eight fresh starts, each one watched from the first moment.
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1); CLIPS=$(find $HOME/dd -path "*SahraUITests.xctest/Samples" -type d | head -1)
  IFS=, read -ra NAMES <<< "$DEVICES"
  for N in "${NAMES[@]}"; do D=$(udid "$N"); T=${N// /-}; xcrun simctl shutdown all 2>/dev/null; within 420 xcrun simctl bootstatus $D -b > /dev/null 2>&1
    { sysctl -n hw.memsize; vm_stat | head -5; } >> "$OUT/stall.txt"
    for I in 1 2 3 4 5 6; do
      within 60 xcrun simctl uninstall $D com.mustafanabil.sahra; within 240 xcrun simctl install $D "$APP"
      PID=$(within 240 xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraStore -SahraSamples "$CLIPS" -AppleLanguages "($([ $((I % 2)) = 0 ] && echo en || echo ar))" | grep -oE "[0-9]+$")
      within 90 sample $PID 25 5 -file "$OUT/start-$T-$I.txt" > /dev/null 2>&1
      echo "$N $I pid $PID cpu $(ps -o %cpu= -o time= -p $PID)" >> "$OUT/stall.txt"
    done; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
  done;;
clip)
  # The opening scene as a film, to judge its movement.
  D=$(udid "iPhone 17"); within 420 xcrun simctl bootstatus $D -b > /dev/null 2>&1; within 240 xcrun simctl install $D "$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1)"
  xcrun simctl status_bar $D override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  for L in en ar; do
    LOOK=$([ $L = en ] && echo light || echo dark); xcrun simctl ui $D appearance $LOOK
    xcrun simctl terminate $D com.mustafanabil.sahra 2>/dev/null; sleep 3
    xcrun simctl io $D recordVideo --codec=h264 --force "$OUT/clip-$L.mov" > /dev/null 2>&1 & REC=$!; sleep 4
    within 240 xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraIntroduction -AppleLanguages "($L)" -SahraAppearance $LOOK > /dev/null 2>&1; sleep 16
    kill -INT $REC; wait $REC
  done; ls -la "$OUT"/clip-* >> "$OUT/status.txt";;
barq)
  # Barq's screens in Merula's colours, posed by Barq itself.
  APP=$(find $HOME/dd -path "*Debug-iphonesimulator/Sahra.app" -type d | head -1)
  IFS=, read -ra NAMES <<< "$DEVICES"
  for N in "${NAMES[@]}"; do D=$(udid "$N"); T=${N// /-}; xcrun simctl shutdown all 2>/dev/null; within 420 xcrun simctl bootstatus $D -b > /dev/null 2>&1; within 240 xcrun simctl install $D "$APP"
    xcrun simctl status_bar $D override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3; xcrun simctl privacy $D grant camera com.mustafanabil.sahra
    for LOOK in "en dark" "ar light" ${BARQ_LOOKS:-}; do set -- $LOOK; xcrun simctl ui $D appearance $2
      for DEMO in ${BARQ_DEMOS:-who receive incoming scan web waiting progress getting done sent move failed splash}; do
        xcrun simctl terminate $D com.mustafanabil.sahra 2>/dev/null
        within 240 xcrun simctl launch $D com.mustafanabil.sahra -SahraTemporaryLibrary -SahraAppearance $2 -AppleLanguages "($1)" -demo $DEMO -splashClock 0.42 > /dev/null 2>&1; sleep 9
        within 60 xcrun simctl io $D screenshot --type=jpeg "$OUT/shots/barq-$T-$1-$2-$DEMO.jpg" > /dev/null 2>&1
      done; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"
    done; done;;
device)
  rm -rf $HOME/Sahra.xcarchive; scripts/archive.sh $HOME/Sahra.xcarchive CODE_SIGNING_ALLOWED=NO > "$OUT/device.txt" 2>&1
  echo "device $?" >> "$OUT/status.txt"; A=$HOME/Sahra.xcarchive/Products/Applications/Sahra.app
  { du -sh $A; ls $A $A/Frameworks; du -sh $A/Frameworks/*; lipo -info $A/Sahra; for F in $A/Frameworks/*.framework; do echo "$(basename $F) $(plutil -extract MinimumOSVersion raw $F/Info.plist) $(plutil -extract CFBundleIdentifier raw $F/Info.plist)"; done; plutil -p $A/Info.plist | head -90; ls $HOME/Sahra.xcarchive/dSYMs; } >> "$OUT/device.txt" 2>&1;;
esac; cp Sahra.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved "$OUT/" 2>/dev/null; [ -z "$PUBLISH" ] || $PUBLISH "$OUT"; done
cp Sahra.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved "$OUT/" 2>/dev/null
cat "$OUT/status.txt"
