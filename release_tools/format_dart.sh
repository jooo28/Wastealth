#!/usr/bin/env bash
# One-time, separate formatting pass for lib/ and test/.
#
#   bash release_tools/format_dart.sh --check   # read-only: reports what would change
#   bash release_tools/format_dart.sh --apply   # formats, then proves it changed layout only
#
# --apply does, in order:
#   1. refuses to run with uncommitted changes (so the pass is its own commit);
#   2. saves a copy of lib/ and test/;
#   3. dart format; dart fix (curly_braces_in_flow_control_structures only:
#      the formatter splits one-line `if (x) return;` statements, which that
#      existing lint then reports); dart format again;
#   4. release_tools/dart_format_equivalence.py: every string literal is
#      unchanged, and code differs only in whitespace, trailing commas and
#      braces around single statements;
#   5. flutter analyze and flutter test.
# If step 4 or 5 fails, lib/ and test/ are put back exactly as they were.
# Commit the result alone, e.g. "style: dart format (layout only)".
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-}"
case "$mode" in
  --check)
    dart format --output=none --set-exit-if-changed lib test && echo "Already formatted." ;;
  --apply)
    if [ -d .git ] && [ -n "$(git status --porcelain)" ]; then
      echo "Commit or stash your changes first, so the formatting is a separate commit." >&2; exit 2
    fi
    backup="$(mktemp -d)"
    trap 'rm -rf "$backup"' EXIT
    cp -a lib test "$backup/"
    restore() { echo "$1 - restoring lib/ and test/." >&2; rm -rf lib test; cp -a "$backup/lib" "$backup/test" .; exit 1; }
    dart format lib test
    dart fix --apply --code=curly_braces_in_flow_control_structures .
    dart format lib test
    for d in lib test; do
      python3 -I release_tools/dart_format_equivalence.py "$backup/$d" "$d" || restore "Equivalence check failed for $d"
    done
    flutter analyze --no-pub || restore "flutter analyze failed"
    flutter test --no-pub || restore "flutter test failed"
    echo "Formatting applied and verified. Review with git diff --stat, then commit it on its own." ;;
  *)
    echo "Usage: $0 --check | --apply" >&2; exit 2 ;;
esac
