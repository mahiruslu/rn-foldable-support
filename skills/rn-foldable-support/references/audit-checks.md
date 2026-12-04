# Audit checks

Ripgrep searches that produce a lead list for audit mode, grouped by the root causes in SKILL.md.
Hits are candidates, not verdicts: open each one and classify it as real / harmless / needs a
device check.

Run them from the app root. Every command uses the same options:

- `-n --no-heading -M 220`: line numbers, one line per hit, long minified lines cut.
- `-g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**'`: generated code out (ripgrep already skips
  `.gitignore`d paths such as `node_modules`).
- Code: `-g '*.{ts,tsx,js,jsx}'`. Add `-g '*.patch'` where noted: `patch-package` patches are where
  patched UI-kit scaling hacks hide, and they are easy to miss.

If ripgrep is not installed, `grep -rnE` with `--include` / `--exclude-dir` works with the same
patterns (on macOS, `\b` and `\s` need GNU grep or ripgrep).

## 1. Frozen dimensions

```bash
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -g '*.patch' -e 'Dimensions\.get\('
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '^(export )?(const|let) \{?[^=]*\b(width|height|SCREEN_WIDTH|SCREEN_HEIGHT|screenWidth|screenHeight|WINDOW_WIDTH|WINDOW_HEIGHT|windowWidth|windowHeight|deviceWidth|deviceHeight)\b[^=]*='
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e 'Dimensions\.addEventListener'
rg -c -g '!**/Pods/**' -g '*.{ts,tsx,js,jsx}' -e 'useWindowDimensions\('
```

Module-level `Dimensions.get` and exported size constants are the most important hits. The last
command counts files that are already reactive.

## 2. Scaling and tablet hacks

```bash
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -g '*.patch' -e '(const|function|let) (get)?(normalize|scale|moderateScale|verticalScale|horizontalScale|responsive|wp|hp)[A-Za-z]*\b\s*(=|\()'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -g '*.patch' -e '(isTablet|isTabletScreen|isNarrowScreen|isLargeScreen|DeviceInfo\.isTablet|Platform\.isPad)'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -g '*.patch' -e '(\* ?(2|0\.5)\b.*(width|Width|size|Size|scale|Scale)|\? ?(2|0\.5) ?: ?1\b)'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -g '*.patch' -e '(width|Width|WIDTH)\s*[<>]=?\s*[0-9]{3}\b'
```

Scaling definitions show where the scale formula lives. Tablet checks, `× 2` / `× 0.5` ternaries
and hard-coded width thresholds usually come in pairs (a hack and its compensation).

## 3. Edge-to-edge and fixed sizes

```bash
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '\b(width|minWidth|maxWidth)\s*:\s*[3-9][0-9]{2,}\b'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '\bheight\s*:\s*(screenHeight|SCREEN_HEIGHT|windowHeight|height)\b'
```

Also inspect the shared screen wrapper and the main layout components by hand: missing max width
there does not show up in a search.

## 4. Imagery

```bash
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '(ImageBackground|resizeMode\s*[=:]\s*.?(stretch|repeat))'
rg -l -g '*.svg' -e 'data:image/(png|jpe?g|webp)'
```

The second command lists SVGs that embed bitmaps (blurry on large screens, heavy).

## 5. Width-dependent components

```bash
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '(pagingEnabled|snapToInterval|snapToOffsets|getItemLayout|scrollToIndex|scrollToOffset)'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '(translationX|dx|velocityX).*(width|Width)'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e "from ['\"](@gorhom/bottom-sheet|react-native-toast-message|react-native-modal|react-native-actions-sheet|burnt|sonner-native)['\"]"
```

Every pager, carousel and snapping list must re-measure and restore its position on width change.
Every sheet/toast/modal library in use needs a max width.

## 6. Insets

```bash
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e '(useSafeAreaInsets|SafeAreaView|initialWindowMetrics)'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '!**/build/**' -g '!**/dist/**' -g '*.{ts,tsx,js,jsx}' -e 'onPress\s*[=:]\s*\{?\s*(\(\)\s*=>\s*)?Keyboard\.dismiss'
```

Check that left/right insets are used, not only top/bottom. A keyboard-dismiss `onPress` on a
screen-root `Pressable` steals gutter scrolls on Android (see SKILL.md).

## 7. Orientation and native config

```bash
rg -n --no-heading -g 'AndroidManifest.xml' -e '(screenOrientation|resizeableActivity|configChanges|maxAspectRatio|minAspectRatio)'
rg -n --no-heading -g '*.gradle' -g '*.gradle.kts' -g 'gradle.properties' -e 'targetSdk(Version)?\s*[=:]?\s*[0-9]+'
rg -n --no-heading -g 'Info.plist' -e '(UISupportedInterfaceOrientations|UIRequiresFullScreen)'
rg -n --no-heading -g 'app.json' -g 'app.config.*' -e '"(orientation|requireFullScreen)"'
rg -n --no-heading -M 220 -g '!**/Pods/**' -g '*.{ts,tsx,js,jsx}' -e '(lockToPortrait|lockToLandscape|lockAsync|ScreenOrientation\.|react-native-orientation)'
```

A portrait lock plus targetSdk ≥ 36 means large screens will show the app in landscape anyway.

## Report

Turn the classified hits into the audit report described in SKILL.md: finding · file:line · root
cause · impact (which size class breaks) · fix · effort, grouped by root cause.
