#!/bin/bash
# Two small corrections before a build for devices. Both can go once the packages carry them.
#
# 1. AetherEngine is written for Xcode 27. One line of its benchmark, which Merula never runs, does not compile for devices on Xcode 26:
#    the older compiler wants to be told that the value may cross threads.
# 2. The FFmpeg frameworks run from iOS 16 on, which is what their binaries say, but their Info.plist asks for iOS 26.
#    App Store Connect compares the two, and Merula supports iOS 18.
set -e
xcodebuild -resolvePackageDependencies -project Sahra.xcodeproj -scheme Sahra -clonedSourcePackagesDirPath "$HOME/spm"
if [[ "$(xcodebuild -version)" == *"Xcode 26"* ]]; then
FILE="$HOME/spm/checkouts/AetherEngine/Sources/AetherEngine/Diagnostics/PerFrameBenchmark.swift"
chmod u+w "$FILE"
sed -i '' 's/func median(_ key: KeyPath<FrameUpscaler.StageTimes, Double>)/func median(_ key: KeyPath<FrameUpscaler.StageTimes, Double> \& Sendable)/' "$FILE"
grep -n "func median" "$FILE"
fi
PLISTS=$(find -L "$HOME/spm" -path "*/ios-arm64*/*.framework/Info.plist" ! -path "*maccatalyst*" 2>/dev/null || true)
[ -n "$PLISTS" ] || { echo "error: the FFmpeg frameworks are not where they used to be"; find -L "$HOME/spm" -maxdepth 4 | head -60; exit 1; }
echo "$PLISTS" | while read -r PLIST; do
  chmod u+w "$PLIST"
  plutil -replace MinimumOSVersion -string 16.0 "$PLIST" && echo "$(basename "$(dirname "$PLIST")") 16.0"
done
