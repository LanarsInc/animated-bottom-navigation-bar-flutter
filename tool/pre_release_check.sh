#!/usr/bin/env bash
#
# Runs the same checks pub.dev applies to a published package:
# static analysis, formatting, publish validation and the pana score.
#
# Usage: tool/pre_release_check.sh [path/to/flutter_sdk]
#
# The Flutter SDK is resolved from the argument, then from the FVM link
# (.fvm/flutter_sdk), then from `flutter` on PATH. pub.dev scores packages with
# the latest stable SDK, so use that one to see every warning it will report.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ $# -gt 0 ]]; then
  FLUTTER_SDK="$(cd "$1" && pwd)"
elif [[ -d .fvm/flutter_sdk ]]; then
  FLUTTER_SDK="$(cd .fvm/flutter_sdk && pwd -P)"
else
  FLUTTER_SDK="$(cd "$(dirname "$(command -v flutter)")/.." && pwd -P)"
fi

FLUTTER="$FLUTTER_SDK/bin/flutter"
DART="$FLUTTER_SDK/bin/dart"
DART_SDK="$FLUTTER_SDK/bin/cache/dart-sdk"

if [[ ! -x "$FLUTTER" ]]; then
  echo "Flutter SDK not found at $FLUTTER_SDK" >&2
  exit 1
fi

FAILED=()

step() {
  echo
  echo "==> $1"
}

check() {
  local name="$1"
  shift
  if "$@"; then
    echo "OK: $name"
  else
    echo "FAILED: $name"
    FAILED+=("$name")
  fi
}

step "Flutter SDK"
"$FLUTTER" --version | head -n 1

step "Resolving dependencies"
"$FLUTTER" pub get >/dev/null || exit 1
(cd example && "$FLUTTER" pub get >/dev/null) || exit 1

step "Static analysis"
check "dart analyze" "$DART" analyze --fatal-infos lib

step "Formatting"
check "dart format" "$DART" format --output=none --set-exit-if-changed lib example/lib test

step "Publish validation"
check "pub publish --dry-run" "$FLUTTER" pub publish --dry-run

step "pana score"
"$DART" pub global activate pana >/dev/null || exit 1

# pana copies the whole package into a temp dir, so analyze a copy without the
# FVM SDK and build artifacts to keep it small.
COPY_DIR="$(mktemp -d)"
trap 'rm -rf "$COPY_DIR"' EXIT
rsync -a --exclude .fvm --exclude build --exclude .dart_tool --exclude .idea ./ "$COPY_DIR/"

PANA_LOG="$COPY_DIR/pana.log"
FLUTTER_ROOT="$FLUTTER_SDK" "$DART" pub global run pana \
  --no-warning \
  --exit-code-threshold 0 \
  --flutter-sdk "$FLUTTER_SDK" \
  --dart-sdk "$DART_SDK" \
  "$COPY_DIR" >"$PANA_LOG" 2>&1
PANA_EXIT=$?

grep -E '^## ' "$PANA_LOG"
grep -E '^Points:' "$PANA_LOG" || tail -n 20 "$PANA_LOG"
if [[ $PANA_EXIT -eq 0 ]]; then
  echo "OK: pana"
else
  echo
  echo "Sections that lost points:"
  # Print every partially or fully failed report section up to the next one.
  awk '/^###? / { show = /^### \[[x~]\]/ } show' "$PANA_LOG"
  echo "FAILED: pana"
  FAILED+=("pana")
fi

echo
if [[ ${#FAILED[@]} -eq 0 ]]; then
  echo "All checks passed."
else
  echo "Failed checks: ${FAILED[*]}"
  exit 1
fi
