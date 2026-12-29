#!/bin/bash
# archive.sh path [settings]: the App Store build, with symbols, for real devices.
set -o pipefail
ARCHIVE=$1; shift
FLAGS=(); [[ "$(xcodebuild -version)" == *"Xcode 26"* ]] && FLAGS=('OTHER_SWIFT_FLAGS=$(inherited) -Xfrontend -solver-scope-threshold=100000000 -Xfrontend -solver-memory-threshold=4000000000 -Xfrontend -solver-expression-time-threshold=900')
scripts/prepare_engine.sh > "$HOME/engine.log" 2>&1 || { cat "$HOME/engine.log"; exit 1; }
tail -12 "$HOME/engine.log"
# From scratch, because Xcode would keep frameworks it copied before they were corrected.
rm -rf "$HOME/dd-release"
xcodebuild archive -derivedDataPath "$HOME/dd-release" -project Sahra.xcodeproj -scheme Sahra -configuration Release -destination "generic/platform=iOS" -archivePath "$ARCHIVE" \
  -clonedSourcePackagesDirPath "$HOME/spm" COMPILER_INDEX_STORE_ENABLE=NO "${FLAGS[@]}" "$@" > "$HOME/archive.log" 2>&1 ||
  { grep -E "error:" "$HOME/archive.log" | sort -u | head -40; tail -20 "$HOME/archive.log"; exit 1; }
