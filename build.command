#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
base="$PWD"
build="${1:-$base/Build}"
mkdir -p "$build"
build="$(cd "$build" && pwd)"
sdk="$(xcrun --show-sdk-path)"
if [ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]; then
    sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
cache="${ORBIT_MODULE_CACHE:-$build/ModuleCache}"
compile_slice() {
    swiftc -sdk "$sdk" -module-cache-path "$cache" -swift-version 5 -target "$1-apple-macos14.0" -O -whole-module-optimization -module-name Orbit Sources/*.swift -o "$build/Orbit-$1"
}
compile_slice arm64 &
one=$!
compile_slice x86_64 &
two=$!
wait "$one"
wait "$two"
app="$build/Orbit.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp -R Resources/* "$app/Contents/Resources/"
lipo -create "$build/Orbit-arm64" "$build/Orbit-x86_64" -output "$app/Contents/MacOS/Orbit"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose=2 "$app"
lipo -info "$app/Contents/MacOS/Orbit"
echo "$app"
