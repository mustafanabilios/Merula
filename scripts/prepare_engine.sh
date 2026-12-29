#!/bin/bash
# AetherEngine is written for Xcode 27. One line of its benchmark, which Sahra never runs, does not compile for devices on Xcode 26:
# the older compiler wants to be told that the value may cross threads. Nothing else in the engine is changed.
set -e
xcodebuild -resolvePackageDependencies -project Sahra.xcodeproj -scheme Sahra -clonedSourcePackagesDirPath "$HOME/spm"
FILE="$HOME/spm/checkouts/AetherEngine/Sources/AetherEngine/Diagnostics/PerFrameBenchmark.swift"
chmod u+w "$FILE"
sed -i '' 's/func median(_ key: KeyPath<FrameUpscaler.StageTimes, Double>)/func median(_ key: KeyPath<FrameUpscaler.StageTimes, Double> \& Sendable)/' "$FILE"
grep -n "func median" "$FILE"
