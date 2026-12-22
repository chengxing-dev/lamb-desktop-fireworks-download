#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
dir=build/Lamb.iconset
mkdir -p "$dir"
for n in 16 32 128 256 512; do
 sips -z "$n" "$n" Artwork/Lamb.png --out "$dir/icon_${n}x${n}.png" >/dev/null
 sips -z "$((2*n))" "$((2*n))" Artwork/Lamb.png --out "$dir/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$dir" -o Resources/Lamb.icns
