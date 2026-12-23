#!/bin/bash
# Usage: xcb.sh <name> <xcodebuild arguments>. Full output goes to out/logs/<name>.log, the useful lines to the console.
set -euo pipefail
name=$1
shift
mkdir -p out/logs out/results
xcodebuild -project Blackout.xcodeproj -scheme Blackout -derivedDataPath out/dd "$@" 2>&1 \
  | tee "out/logs/$name.log" \
  | python3 .github/scripts/ci.py report "$name"
