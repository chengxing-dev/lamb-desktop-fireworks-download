#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="${1:-build/小羊桌面烟花.app}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/ModuleCache
cp Info.plist "$app/Contents/"
cp Resources/* "$app/Contents/Resources/"
xcrun swiftc -j 4 -module-cache-path "$PWD/build/ModuleCache" -target arm64-apple-macos13.0 -O Sources/*.swift -o "$app/Contents/MacOS/Startide"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
