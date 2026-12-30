#!/usr/bin/env bash
# Makes the small pictures of the first page (web/shots/) from the full ones in assets/.
# Run it again after a picture in assets/ has changed: bash tool/shots.sh
# Needs cwebp (Homebrew: webp).
#
#   <folder>-<name>-400.webp and -720.webp   a screen, for a phone and for a sharp laptop
#   icon-<name>.webp                         an app icon, 144 pixels wide
#   demo-<name>[-full][-night].webp          a demo of /services/, drawn by the app itself
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=web/shots
mkdir -p "$OUT"

shot() {
  local file="$1" folder name width
  folder="$(basename "$(dirname "$file")")"
  name="$(basename "$file" .webp)"
  for width in 400 720; do
    # A picture that is smaller than this is never made larger.
    local real
    real="$(sips -g pixelWidth "$file" | awk '/pixelWidth/{print $2}')"
    cwebp -quiet -q 74 -m 6 -sharp_yuv -resize "$((real < width ? real : width))" 0 \
      "$file" -o "$OUT/$folder-$name-$width.webp"
  done
}

flutter test test/look/demo_shots_test.dart > /dev/null
for file in build/demo-shots/*.png; do
  cwebp -quiet -q 80 -m 6 -sharp_yuv "$file" -o "$OUT/$(basename "$file" .png).webp" &
done

for file in assets/screenshots/*/*.webp assets/reel/*.webp; do shot "$file" & done
for file in assets/icons/*.png; do
  cwebp -quiet -q 86 -m 6 -resize 144 0 "$file" -o "$OUT/icon-$(basename "$file" .png).webp" &
done
wait
echo "$(find "$OUT" -name '*.webp' | wc -l | tr -d ' ') pictures, $(du -sh "$OUT" | cut -f1)"
