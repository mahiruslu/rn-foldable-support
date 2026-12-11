# Audit checks

Search patterns that produce a lead list for audit mode, grouped by the root causes in SKILL.md.
Hits are candidates, not verdicts: open each one and classify it as real / harmless / needs a
device check.

How to search:

- Use the code search tool you have (the Grep tool, ripgrep or similar) from the app root, with line
  numbers, one line per hit, and very long minified lines cut short.
- Search source files: `*.ts`, `*.tsx`, `*.js`, `*.jsx`.
- Skip generated and vendored folders: `Pods`, `build`, `dist` and the third-party dependency folder.
- Where a section says **+ patches**, also search the project's `patches/` folder (`*.patch`). Patched
  UI-kit scaling hacks hide there and are easy to miss.
- The patterns are regular expressions. `\b` and `\s` need a regex engine that supports them (the
  default BSD tools on macOS do not).

## 1. Frozen dimensions

Patterns (source **+ patches** for the first):

```text
Dimensions\.get\(
^([a-z]+ )?(const|let) \{?[^=]*\b(width|height|SCREEN_WIDTH|SCREEN_HEIGHT|screenWidth|screenHeight|WINDOW_WIDTH|WINDOW_HEIGHT|windowWidth|windowHeight|deviceWidth|deviceHeight)\b[^=]*=
Dimensions\.addEventListener
useWindowDimensions\(
```

Module-level `Dimensions.get` and top-level size constants are the most important hits. Count the
files matching the last pattern to see how much is already reactive.

## 2. Scaling and tablet hacks

Patterns (source **+ patches**):

```text
(const|function|let) (get)?(normalize|scale|moderateScale|verticalScale|horizontalScale|responsive|wp|hp)[A-Za-z]*\b\s*(=|\()
(isTablet|isTabletScreen|isNarrowScreen|isLargeScreen|DeviceInfo\.isTablet|Platform\.isPad)
(\* ?(2|0\.5)\b.*(width|Width|size|Size|scale|Scale)|\? ?(2|0\.5) ?: ?1\b)
(width|Width|WIDTH)\s*[<>]=?\s*[0-9]{3}\b
```

Scaling definitions show where the scale formula lives. Tablet checks, `× 2` / `× 0.5` ternaries
and hard-coded width thresholds usually come in pairs (a hack and its compensation).

## 3. Edge-to-edge and fixed sizes

```text
\b(width|minWidth|maxWidth)\s*:\s*[3-9][0-9]{2,}\b
\bheight\s*:\s*(screenHeight|SCREEN_HEIGHT|windowHeight|height)\b
```

Also inspect the shared screen wrapper and the main layout components by hand: missing max width
there does not show up in a search.

## 4. Imagery

```text
(ImageBackground|resizeMode\s*[=:]\s*.?(stretch|repeat))
```

Also list the `*.svg` files whose content contains an embedded PNG, JPEG or WebP data block: those
SVGs carry bitmaps, which blur on large screens and are heavy.

## 5. Width-dependent components

```text
(pagingEnabled|snapToInterval|snapToOffsets|getItemLayout|scrollToIndex|scrollToOffset)
(translationX|dx|velocityX).*(width|Width)
from ['"](@gorhom/bottom-sheet|react-native-toast-message|react-native-modal|react-native-actions-sheet|burnt|sonner-native)['"]
```

Every pager, carousel and snapping list must re-measure and restore its position on width change.
Every sheet/toast/modal library in use needs a max width.

## 6. Insets

```text
(useSafeAreaInsets|SafeAreaView|initialWindowMetrics)
onPress\s*[=:]\s*\{?\s*(\(\)\s*=>\s*)?Keyboard\.dismiss
```

Check that left/right insets are used, not only top/bottom. A keyboard-dismiss `onPress` on a
screen-root `Pressable` steals gutter scrolls on Android (see SKILL.md).

## 7. Orientation and native config

| Where to look | Pattern |
| --- | --- |
| `AndroidManifest.xml` | `(screenOrientation\|resizeableActivity\|configChanges\|maxAspectRatio\|minAspectRatio)` |
| Gradle build files | `targetSdk(Version)?\s*[=:]?\s*[0-9]+` |
| `Info.plist` | `(UISupportedInterfaceOrientations\|UIRequiresFullScreen)` |
| Expo app config | `"(orientation\|requireFullScreen)"` |
| Source files | `(lockToPortrait\|lockToLandscape\|lockAsync\|ScreenOrientation\.\|react-native-orientation)` |

(In the table, `\|` stands for a plain `|` in the regex.)

A portrait lock plus targetSdk ≥ 36 means large screens will show the app in landscape anyway.

## Report

Turn the classified hits into the audit report described in SKILL.md: finding · file:line · root
cause · impact (which size class breaks) · fix · effort, grouped by root cause.
