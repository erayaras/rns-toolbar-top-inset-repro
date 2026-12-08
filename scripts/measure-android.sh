#!/bin/bash
# measure-android.sh SERIAL APK OUT_DIR [BUTTON...] : installs APK on the device/emulator SERIAL and launches it, taps
# each BUTTON by its title (for example "Variant nested-push", "Push second screen"), then, on the measured screen and
# after each of four taps on "Toggle top inset", records the "Header title" bounds (uiautomator dump) and a
# screenshot. Prints one line per step: step, the screen's disableTopInsetApplication text, title bounds.
set -euo pipefail
SERIAL=${1:?serial}
APK=${2:?apk}
OUT=${3:?out dir}
shift 3
PKG=com.example.rnstoolbarinsetrepro
ADB=(adb -s "$SERIAL")
mkdir -p "$OUT"
"${ADB[@]}" uninstall "$PKG" > /dev/null 2>&1 || true
"${ADB[@]}" install "$APK" > /dev/null
"${ADB[@]}" shell am start -n "$PKG/.MainActivity" > /dev/null
sleep 6

dump() {
  "${ADB[@]}" shell uiautomator dump /sdcard/ui.xml > /dev/null
  "${ADB[@]}" exec-out cat /sdcard/ui.xml
}
# bounds_of TEXT : bounds of the first node whose text starts with TEXT (any letter case), read from stdin.
bounds_of() {
  python3 -I -c 'import re,sys; m=re.search(r"text=\"(?i:" + re.escape(sys.argv[1]) + r")[^\"]*\"[^>]*?bounds=\"([^\"]+)\"", sys.stdin.read()); print(m.group(1) if m else "none")' "$1"
}
tap_text() {
  local b x y
  b=$(dump | bounds_of "$1")
  [ "$b" = none ] && { echo "button not found: $1" >&2; exit 1; }
  read -r x y < <(python3 -I -c 'import re,sys; a=list(map(int,re.findall(r"\d+",sys.argv[1]))); print((a[0]+a[2])//2,(a[1]+a[3])//2)' "$b")
  "${ADB[@]}" shell input tap "$x" "$y"
  sleep 2
}
record() {
  local step=$1 xml
  xml=$(dump)
  "${ADB[@]}" exec-out screencap -p > "$OUT/$step.png"
  echo "$step | $(printf '%s' "$xml" | python3 -I -c 'import re,sys; m=re.search(r"text=\"(disableTopInsetApplication[^\"]*)\"", sys.stdin.read()); print(m.group(1) if m else "none")') | title: $(printf '%s' "$xml" | bounds_of 'Header title')"
}
for button in "$@"; do tap_text "$button"; done
{
  record start
  for i in 1 2 3 4; do tap_text 'Toggle top inset'; record "toggle$i"; done
} | tee "$OUT/steps.txt"
