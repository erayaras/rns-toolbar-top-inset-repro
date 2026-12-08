#!/bin/bash
# build-android.sh : expo prebuild (android) + Gradle assembleRelease; copies the APK to build/app-release.apk.
# The Release APK embeds its JS bundle, so no Metro is needed. Set RNS_PATCH=1 to apply patches/fix.patch to
# node_modules/react-native-screens first (the proposed one-line fix) and write build/app-release-fixed.apk.
# PREBUILD=0 reuses an existing android/ folder (a JS-only change).
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build/app-release.apk
if [ "${RNS_PATCH:-0}" = 1 ]; then
  patch -p1 -N -d node_modules/react-native-screens < patches/fix.patch
  OUT=build/app-release-fixed.apk
fi
[ -d android ] && [ "${PREBUILD:-1}" = 0 ] || npx expo prebuild --platform android --clean --no-install
(cd android && ./gradlew assembleRelease --no-daemon)
mkdir -p build
cp android/app/build/outputs/apk/release/app-release.apk "$OUT"
if [ "${RNS_PATCH:-0}" = 1 ]; then
  patch -p1 -R -d node_modules/react-native-screens < patches/fix.patch
fi
echo "built $OUT"
