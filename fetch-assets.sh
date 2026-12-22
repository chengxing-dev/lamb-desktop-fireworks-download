#!/bin/bash
# Restore only missing binary assets from the verified upstream archive.
set -euo pipefail
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
archive="${1:-$tmp/source.zip}"
if [[ $# -eq 0 ]]; then
  curl --fail --location --retry 2 --output "$archive" 'https://github.com/chengxing-dev/lamb-desktop-fireworks-download/releases/download/v3.6/Lamb-3.6-source.zip'
fi
expected=2295aed31572d13d0cb53137c19d4469751f0d5787913daa6392869cc31f1d91
actual=$(shasum -a 256 < "$archive" | awk '{print $1}')
[[ "$expected" == "$actual" ]] || { echo "源码包校验失败" >&2; exit 1; }
unzip -qn "$archive" 'Resources/*.png' 'Resources/*.icns' 'Resources/*.wav' 'Resources/*.webp' 'Artwork/*.png' 'Artwork/*.pdf' 'Tools/Field/*.pcm'
echo '素材已就绪。'
