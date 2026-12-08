# react-native-screens: the first `disableTopInsetApplication` change keeps the status-bar padding when the header became visible after mount (Android)

Minimal reproduction. A native-stack header that is mounted hidden and then shown keeps its status-bar top padding the first time `disableTopInsetApplication` turns `true`. The second and later changes work.

## Result

Android 16 emulator (`sdk_gphone64_arm64`, 1080 × 2400 px, 420 dpi, gesture navigation), Release build, react-native-screens 4.31.0. Top of the header title (`Header title`) in px, from `uiautomator dump`, after the variant's buttons and then after each tap on **Toggle top inset**:

| Variant | start (`false`) | toggle 1 (`true`) | toggle 2 (`false`) | toggle 3 (`true`) | toggle 4 (`false`) |
|---|---|---|---|---|---|
| `flat`: one stack, header visible | 170 | 38 | 170 | 38 | 170 |
| `nested`: inside a stack with a hidden header | 170 | 38 | 170 | 38 | 170 |
| `push`: second screen pushed | 170 | 38 | 170 | 38 | 170 |
| `nested-push` | 170 | 38 | 170 | 38 | 170 |
| **`show-header`: mounted with `hidden: true`, then shown** | 170 | **170** | 170 | 38 | 170 |
| `show-header` with the fix below | 170 | 38 | 170 | 38 | 170 |

132 px is the status-bar height on this device. In `show-header` the first `true` leaves the title 132 px too low; the header still carries the status-bar padding.

| `show-header`, first toggle: before | with the fix |
|---|---|
| ![before](docs/show-header-first-toggle-before.png) | ![after](docs/show-header-first-toggle-after.png) |

## Cause

Read from `CustomToolbar` (`android/src/main/java/com/swmansion/rnscreens/CustomToolbar.kt`, `legacy/CustomToolbar.kt` on `main`) and `ScreenStackHeaderConfig`, and consistent with the measurements above and the one-line fix below (no native callback trace was taken):

1. `onAttachedToWindow()` calls `applyDecorViewTopInsetIfNeeded()`. While no `onApplyWindowInsets` has run yet (`insetsAppliedFromListener` is false), it pads the toolbar by the decor view's top inset through `applyExactPadding(...)`, but leaves `lastInsets` at `InsetsCompat.NONE`.
2. The first change of `consumeTopInset` (from `disableTopInsetApplication`) calls `toolbar.requestApplyInsets()`. That `onApplyWindowInsets` computes the new insets with the top off: `(0, 0, 0, 0)` here. If no listener pass ran before, that equals `lastInsets` (`NONE`), so `applyExactPadding` is skipped and the decor-view top padding stays.
3. From then on `lastInsets` follows the listener, so later changes are applied.

That only `show-header` fails suggests that a header shown on an already-mounted screen gets no insets pass before the first toggle, while a newly mounted screen does.

## Fix

Record the padding applied from the decor view as the last applied insets, so the next listener pass compares against what the toolbar actually has:

```kotlin
if (topInset > 0) {
    lastInsets = InsetsCompat.of(paddingLeft, topInset, paddingRight, paddingBottom)
    applyExactPadding(paddingLeft, topInset, paddingRight, paddingBottom)
}
```

`patches/fix.patch` applies it to 4.31.0; the last table row is that build.

## Versions

- react-native-screens 4.31.0 (the same code in 4.32.0-nightly-20261207 and on `main` as `legacy/CustomToolbar.kt`; first seen on 4.30.1)
- react-native 0.88.0 (New Architecture, Hermes, edge-to-edge), expo 58.0.19; `overrides` in `package.json` pin the expo / @expo / @react-native packages to one consistent SDK 58 set
- react-native-safe-area-context 5.10.1

## The app

`App.tsx` is the whole app: a list of variants; each mounts a `ScreenStack` after the tap. On the screen titled `Header title`, **Toggle top inset** flips `headerConfig.disableTopInsetApplication`; the line above it shows the current value and the number of toggles.

## Steps

```bash
npm install
scripts/build-android.sh                      # expo prebuild + Gradle assembleRelease → build/app-release.apk
RNS_PATCH=1 PREBUILD=0 scripts/build-android.sh   # the same with patches/fix.patch → build/app-release-fixed.apk
scripts/measure-variants.sh <adb serial> build/app-release.apk out/
```

By hand: install `build/app-release.apk`, open it, tap **Variant show-header**, **Show header**, then **Toggle top inset**. The header keeps its status-bar padding. Tap it twice more: now the padding goes away as expected.
