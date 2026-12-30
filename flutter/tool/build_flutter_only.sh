#!/usr/bin/env bash
# The whole site as one Flutter app. This is the live site: firebase.json serves build/flutter_only.
# Run from anywhere: bash tool/build_flutter_only.sh
#
# Then, from the root of the repo, for the live site:
#   firebase deploy --only hosting
# or for a preview link that search engines skip:
#   firebase hosting:channel:deploy all-flutter --expires 14d -c firebase.flutter_only.json
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="$PWD/build/flutter_only"
fail() { echo "FAIL: $*" >&2; exit 1; }

rm -rf "$OUT"
flutter build web --wasm --release --no-web-resources-cdn --strip-wasm --target lib/main.dart -o "$OUT"

# Files of the HTML version, and engine files that no browser is sent (see tool/build.sh).
rm -rf "$OUT"/shots "$OUT"/canvaskit/wimp* "$OUT"/canvaskit/*webparagraph*
rm -f "$OUT"/site.js "$OUT"/demo.js "$OUT"/brief.js "$OUT"/flutter.js.map
find "$OUT/canvaskit" -name '*.symbols' -delete
cp tool/flutter_only/index.html "$OUT/index.html"
dart run tool/site_files.dart "$OUT"

for f in main.dart.wasm main.dart.mjs main.dart.js flutter_bootstrap.js favicon.png Sajon-Shrestha-CV.pdf \
  og/home.png sitemap.xml robots.txt \
  assets/assets/fonts/Anybody-Variable.ttf assets/assets/fonts/Figtree-Variable.ttf assets/assets/photo/cover.webp; do
  [ -f "$OUT/$f" ] || fail "$f is missing"
done
grep -q '"useLocalCanvasKit":true' "$OUT/flutter_bootstrap.js" || fail "the engine is not served from our own host"

# The app files keep their names from build to build, and they only work as a set. A browser that held
# one old file and fetched one new one stayed on the loading screen (2026-12-30). So every address
# carries a mark of this build.
stamp() { cat "$@" | shasum | cut -c1-10; }
app="$(stamp "$OUT"/main.dart.wasm "$OUT"/main.dart.mjs "$OUT"/main.dart.js)"
for f in main.dart.wasm main.dart.mjs main.dart.js; do
  grep -q "\"$f\"" "$OUT/flutter_bootstrap.js" || fail "flutter_bootstrap.js does not name $f"
  sed -i.bak "s|\"$f\"|\"$f?v=$app\"|g" "$OUT/flutter_bootstrap.js"
done
start="$(stamp "$OUT/flutter_bootstrap.js")"
sed -i.bak "s|src=\"flutter_bootstrap.js\"|src=\"flutter_bootstrap.js?v=$start\"|" "$OUT/index.html"
rm -f "$OUT"/*.bak
grep -q "flutter_bootstrap.js?v=$start" "$OUT/index.html" || fail "index.html did not get the mark of this build"

gz() { gzip -c "$1" | wc -c | tr -d ' '; }
total=0
for f in index.html flutter_bootstrap.js main.dart.wasm main.dart.mjs canvaskit/skwasm.wasm canvaskit/skwasm.js \
  assets/assets/fonts/Anybody-Variable.ttf assets/assets/fonts/Figtree-Variable.ttf; do
  g=$(gz "$OUT/$f"); total=$((total + g))
  printf '  %-44s %9s gzip\n' "$f" "$g"
done
printf '  before the first frame, without pictures: %d KB\n' $((total / 1024))
echo "build ok"
