#!/usr/bin/env bash
# Analyze, test, export the site copy, then run the humanize meter on every page.
# Run from anywhere: bash tool/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== flutter analyze"
flutter analyze

echo "== flutter test"
flutter test

echo "== export copy"
rm -rf build/copy
dart run tool/export_copy.dart

echo "== humanize"
HUMANIZE="$HOME/.claude/skills/humanize/humanize_check.py"
shopt -s nullglob
files=(build/copy/*.md)
if [ ${#files[@]} -eq 0 ]; then
  echo "humanize: no copy files exported yet, so nothing was checked."
  exit 0
fi

failed=0
for f in "${files[@]}"; do
  # Silent means the page passed. Anything printed is a report to fix in lib/content/copy.dart.
  report="$(python3 "$HUMANIZE" --hook --kind prose "$f" 2>&1 || true)"
  if [ -n "$report" ]; then
    echo "-- $f"
    echo "$report"
    failed=1
  fi
done

if [ "$failed" -ne 0 ]; then
  echo "humanize: FAILED, fix the pages above."
  exit 1
fi
echo "humanize: all ${#files[@]} pages passed."
