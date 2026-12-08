#!/bin/bash
# measure-variants.sh SERIAL APK OUT_DIR : runs measure-android.sh once per variant (fresh install and launch each),
# writing OUT_DIR/<variant>/ and a combined OUT_DIR/summary.txt.
set -euo pipefail
SERIAL=${1:?serial}
APK=${2:?apk}
OUT=${3:?out dir}
M="$(dirname "$0")/measure-android.sh"
mkdir -p "$OUT"
: > "$OUT/summary.txt"
run() {
  local name=$1
  shift
  echo "== $name" | tee -a "$OUT/summary.txt"
  "$M" "$SERIAL" "$APK" "$OUT/$name" "$@" | tee -a "$OUT/summary.txt"
}
run flat 'Variant flat'
run nested 'Variant nested'
run push 'Variant push' 'Push second screen'
run nested-push 'Variant nested-push' 'Push second screen'
run show-header 'Variant show-header' 'Show header'
