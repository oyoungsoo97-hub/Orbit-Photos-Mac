#!/bin/bash
# Generates its own fixtures. Does not read the user's Photos library.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Build
run=$(mktemp -d "$PWD/Build/Checks.XXXXXX")
sdk=$(xcrun --show-sdk-path)
if [ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]; then
    sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
echo "Test files in $run"
opts=(-sdk "$sdk" -module-cache-path "${ORBIT_MODULE_CACHE:-$PWD/Build/ModuleCache}" -swift-version 5 -target "$(uname -m)-apple-macos14.0" -O -whole-module-optimization)
engine=(Sources/{Language,Strings,Evidence,Analysis,Model,Advice,AnalysisCache,Progress,ScanPipeline}.swift)
swiftc "${opts[@]}" "${engine[@]}" Sources/Store.swift Tools/Tests.swift -o "$run/tests"
swiftc "${opts[@]}" "${engine[@]}" Tools/Benchmark.swift -o "$run/bench"
swiftc "${opts[@]}" -D ORBIT_TEST Sources/*.swift Tools/PerformanceTests.swift -o "$run/validate"
"$run/tests" "$run/unit" Resources
"$run/bench" "$run/photos" prepare Resources/Demo.png
for mode in first repeat; do
    ORBIT_REPORT="$run/$mode.txt" "$run/bench" "$run/photos" "$run/cache"
done
cmp "$run/first.txt" "$run/repeat.txt"
"$run/validate" "$run/photos" "$run/validation"
echo "All checks passed. Preview images in $run/validation"
