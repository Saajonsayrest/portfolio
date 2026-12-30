#!/usr/bin/env bash
# Full release build, then prerender, then the output checks.
# Run from anywhere: bash tool/build.sh
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=build/web
fail() { echo "FAIL: $*" >&2; exit 1; }

# Start empty, so a page that has a new address does not stay in the build at its old one.
rm -rf "$OUT"

echo "== flutter build web: the live phone of /services/"
flutter build web --wasm --release --no-web-resources-cdn --strip-wasm --target lib/main_demo.dart
# A debugging file that Flutter adds since 3.50. No visitor needs it.
rm -f "$OUT/flutter.js.map"
# Engine files that no browser of ours is ever sent: the unfinished next engine, the trial text
# engine, and the name tables for debugging.
rm -rf "$OUT"/canvaskit/wimp* "$OUT"/canvaskit/*webparagraph*
find "$OUT/canvaskit" -name '*.symbols' -delete

echo "== prerender"
dart run tool/prerender.dart

echo "== output checks"
[ -f "$OUT/main.dart.wasm" ] || fail "main.dart.wasm is missing"
[ -f "$OUT/main.dart.js" ] || fail "main.dart.js (the JS fallback) is missing"
grep -q '"useLocalCanvasKit":true' "$OUT/flutter_bootstrap.js" \
  || fail "CanvasKit is not served from our own host (--no-web-resources-cdn lost?)"

# Every HTML file must carry <base href="/">.
while IFS= read -r html; do
  grep -q '<base href="/">' "$html" || fail "$html has no <base href=\"/\">"
done < <(find "$OUT" -name '*.html')

# Google addresses may sit inside the four engine files only. They are dead defaults there:
# the CanvasKit one is skipped by useLocalCanvasKit, the font one is only for a missing glyph.
# Anywhere else (our HTML, assets, copy) a match is a real third-party request.
ENGINE_FILES="flutter.js flutter_bootstrap.js main.dart.js main.dart.wasm"
unexpected=""
while IFS= read -r f; do
  name="${f#"$OUT"/}"
  case " $ENGINE_FILES " in
    *" $name "*) ;;
    *) unexpected="$unexpected $name" ;;
  esac
done < <(grep -rla -E 'gstatic|googleapis' "$OUT" || true)
[ -z "$unexpected" ] || fail "Google addresses found outside the engine files:$unexpected"

# The plain page loads the same two fonts as the app, from the same addresses.
for font in assets/fonts/*.ttf; do
  [ -f "$OUT/assets/$font" ] || fail "$font is not in the build"
  grep -q "href=\"assets/$font\"" "$OUT/index.html" || fail "index.html does not preload $font"
done

# The pages are HTML. Their scripts and every picture they name are in the build.
for f in site.js brief.js demo.js; do [ -f "$OUT/$f" ] || fail "$f is missing"; done
grep -q 'src="brief.js"' "$OUT/contact/index.html" || fail "the form of Contact has no script"
grep -q 'src="demo.js"' "$OUT/services/index.html" || fail "the phone of Services has no script"
# web/demo.js puts "-night" into the names of the demo pictures itself.
for f in "$OUT"/shots/demo-*.webp; do
  case "$f" in *-night.webp) ;; *) [ -f "${f%.webp}-night.webp" ] || fail "$f has no picture for the night" ;; esac
done
while IFS= read -r picture; do
  [ -f "$OUT$picture" ] || fail "a page shows $picture, which is not in the build"
done < <(find "$OUT" -name '*.html' -exec grep -ohE '/shots/[a-z0-9-]+\.webp' {} + | sort -u)

# The start of the app kept the settings that matter, and no service worker is registered.
grep -q 'hostElement' "$OUT/flutter_bootstrap.js" || fail "flutter_bootstrap.js lost hostElement"
grep -q 'fontFallbackBaseUrl' "$OUT/flutter_bootstrap.js" || fail "flutter_bootstrap.js lost fontFallbackBaseUrl"
# The loader code inside the file mentions service workers. Only a settings object passed to load() registers one.
grep -Eq 'serviceWorkerSettings ?: ?\{' "$OUT/flutter_bootstrap.js" && fail "flutter_bootstrap.js registers a service worker"

# Every route has its own page. The sitemap is written from the same list as the router.
[ -f "$OUT/sitemap.xml" ] || fail "sitemap.xml is missing"
pages=0
while IFS= read -r url; do
  path="/${url#*://*/}"
  if [ "$path" = "/" ]; then file="$OUT/index.html"; else file="$OUT${path}index.html"; fi
  [ -f "$file" ] || fail "no page file for $path ($file)"
  grep -q "<link rel=\"canonical\" href=\"$url\">" "$file" || fail "$file has no canonical link to $url"
  grep -q '<div id="shell">' "$file" || fail "$file has no shell"
  grep -q '<h1' "$file" || fail "$file has no h1"
  grep -q -e '<!--HEAD-->' -e '<!--SHELL-->' "$file" && fail "$file still has a template marker"
  image="$(sed -n 's|.*<meta property="og:image" content="[^"]*://[^/]*\([^"]*\)">.*|\1|p' "$file" | head -n 1)"
  [ -n "$image" ] && [ -f "$OUT$image" ] || fail "$file points at a share image that is missing ($image)"
  pages=$((pages + 1))
done < <(sed -n 's|.*<loc>\(.*\)</loc>.*|\1|p' "$OUT/sitemap.xml")
[ "$pages" -ge 12 ] || fail "only $pages pages in the sitemap, expected at least 12"
[ -f "$OUT/404.html" ] || fail "404.html is missing"
grep -q 'noindex' "$OUT/404.html" || fail "404.html can be indexed"
grep -q '^Sitemap: https://' "$OUT/robots.txt" || fail "robots.txt has no sitemap line"
echo "  $pages pages, 404.html, sitemap.xml and robots.txt are in place"

# Share images stay under 300 KB, the size WhatsApp still shows as a large preview.
for img in "$OUT"/og/*.png; do
  [ "$(wc -c < "$img" | tr -d ' ')" -le $((300 * 1024)) ] || fail "$img is over 300 KB"
done

gz() { gzip -c "$1" | wc -c | tr -d ' '; }

echo "== the first screen of Home (budget: 300 KB)"
first=0
for f in index.html site.js assets/assets/fonts/Anybody-Variable.ttf assets/assets/fonts/Figtree-Variable.ttf \
  assets/assets/photo/cover.webp; do
  g=$(gz "$OUT/$f"); first=$((first + g))
  printf '  %-44s %9s gzip\n' "$f" "$g"
done
printf '  together: %d KB\n' $((first / 1024))
[ "$first" -le $((300 * 1024)) ] || fail "the first screen is over 300 KB"

echo "== the live phone, fetched on Services after the page (budget: compressed, 3.5 MB; fonts 500 KB)"
total=0
for f in main.dart.wasm main.dart.mjs skwasm.wasm skwasm.js flutter.js flutter_bootstrap.js; do
  case "$f" in
    skwasm.wasm | skwasm.js) p="$OUT/canvaskit/$f" ;;
    *) p="$OUT/$f" ;;
  esac
  raw=$(wc -c < "$p" | tr -d ' '); g=$(gz "$p"); total=$((total + g))
  printf '  %-24s %9s raw %9s gzip\n' "$f" "$raw" "$g"
done
fonts_raw=0; fonts_gz=0
for f in assets/fonts/*.ttf; do
  fonts_raw=$((fonts_raw + $(wc -c < "$f" | tr -d ' '))); fonts_gz=$((fonts_gz + $(gz "$f")))
done
total=$((total + fonts_gz))
printf '  %-24s %9s raw %9s gzip\n' "fonts (2 files)" "$fonts_raw" "$fonts_gz"
printf '  estimate, wasm path:     %d KB gzip (the network panel gives the real number in phase 9)\n' $((total / 1024))
[ "$fonts_raw" -le $((500 * 1024)) ] || fail "the fonts (Anybody and Figtree) are over 500 KB"

echo "build ok"
