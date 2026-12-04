#!/usr/bin/env bash
# Lists foldable / large-screen risk candidates in a React Native project, grouped by root cause.
# Usage: audit.sh [app-root]   (default: current directory)
# Also scans patch-package files, where patched UI-kit scaling hacks often hide.
# Output is a lead list for manual review, not a verdict.

set -uo pipefail

ROOT="${1:-.}"
MAX_HITS="${MAX_HITS:-40}"
MAX_LINE="${MAX_LINE:-220}"

if command -v rg >/dev/null 2>&1; then
  search() {
    rg -n --no-heading --color never \
      --glob '!**/node_modules/**' --glob '!**/Pods/**' --glob '!**/build/**' \
      --glob '!**/.git/**' --glob '!**/dist/**' --glob '!**/__snapshots__/**' \
      "$@" "$ROOT" 2>/dev/null
  }
else
  search() {
    local pattern="$1"; shift
    local includes=()
    for arg in "$@"; do
      case "$arg" in
        --glob=*) includes+=("--include=${arg#--glob=}") ;;
      esac
    done
    grep -rnE "$pattern" "${includes[@]}" \
      --exclude-dir=node_modules --exclude-dir=Pods --exclude-dir=build \
      --exclude-dir=.git --exclude-dir=dist --exclude-dir=__snapshots__ \
      "$ROOT" 2>/dev/null
  }
fi

CODE_GLOBS=(--glob='*.ts' --glob='*.tsx' --glob='*.js' --glob='*.jsx')
CODE_AND_PATCH_GLOBS=("${CODE_GLOBS[@]}" --glob='*.patch')

section() {
  local title="$1" pattern="$2"; shift 2
  local hits count
  if command -v rg >/dev/null 2>&1; then
    hits="$(search -e "$pattern" "$@")"
  else
    hits="$(search "$pattern" "$@")"
  fi
  count=0
  [ -n "$hits" ] && count="$(printf '%s\n' "$hits" | wc -l | tr -d ' ')"
  printf '\n## %s (%s)\n' "$title" "$count"
  [ "$count" -eq 0 ] && return
  printf '%s\n' "$hits" | head -n "$MAX_HITS" | cut -c1-"$MAX_LINE"
  [ "$count" -gt "$MAX_HITS" ] && printf '… %s more (raise MAX_HITS to see all)\n' "$((count - MAX_HITS))"
}

printf '# Foldable / large-screen audit: %s\n' "$(cd "$ROOT" && pwd)"

printf '\n# 1. Frozen dimensions\n'
section 'Dimensions.get (frozen if read at module scope or cached)' 'Dimensions\.get\(' "${CODE_AND_PATCH_GLOBS[@]}"
section 'Module-level screen-size constants' '^(export )?(const|let) \{?[^=]*\b(width|height|SCREEN_WIDTH|SCREEN_HEIGHT|screenWidth|screenHeight|WINDOW_WIDTH|WINDOW_HEIGHT|windowWidth|windowHeight|deviceWidth|deviceHeight)\b[^=]*=' "${CODE_GLOBS[@]}"
section 'Dimensions change listeners (often a sign of manual syncing)' "Dimensions\.addEventListener" "${CODE_GLOBS[@]}"
section 'useWindowDimensions (good; shows how much is already reactive)' 'useWindowDimensions\(' "${CODE_GLOBS[@]}"

printf '\n# 2. Scaling and tablet hacks\n'
section 'Scaling helper definitions' '(const|function|let) (get)?(normalize|scale|moderateScale|verticalScale|horizontalScale|responsive|wp|hp)[A-Za-z]*\b\s*(=|\()' "${CODE_AND_PATCH_GLOBS[@]}"
section 'Tablet / narrow-screen checks' '(isTablet|isTabletScreen|isNarrowScreen|isLargeScreen|DeviceInfo\.isTablet|Platform\.isPad)' "${CODE_AND_PATCH_GLOBS[@]}"
section 'Suspicious ×2 / ×0.5 compensations' '(\* ?(2|0\.5)\b.*(width|Width|size|Size|scale|Scale)|\? ?(2|0\.5) ?: ?1\b)' "${CODE_AND_PATCH_GLOBS[@]}"
section 'Hard-coded width thresholds' '(width|Width|WIDTH)\s*[<>]=?\s*[0-9]{3}\b' "${CODE_AND_PATCH_GLOBS[@]}"

printf '\n# 3. Edge-to-edge and fixed sizes\n'
section 'Large fixed widths (>= 300)' '\b(width|minWidth|maxWidth)\s*:\s*[3-9][0-9]{2,}\b' "${CODE_GLOBS[@]}"
section 'Fixed full-screen heights' '\bheight\s*:\s*(screenHeight|SCREEN_HEIGHT|windowHeight|height)\b' "${CODE_GLOBS[@]}"

printf '\n# 4. Imagery\n'
section 'ImageBackground / full-screen images' '(ImageBackground|resizeMode\s*[=:]\s*.?(stretch|repeat))' "${CODE_GLOBS[@]}"
section 'SVGs with embedded bitmaps' 'data:image/(png|jpe?g|webp)' --glob='*.svg'

printf '\n# 5. Width-dependent components\n'
section 'Paging / snapping lists' '(pagingEnabled|snapToInterval|snapToOffsets|getItemLayout|scrollToIndex|scrollToOffset)' "${CODE_GLOBS[@]}"
section 'Width-based thresholds (swipe, gestures)' '(translationX|dx|velocityX).*(width|Width)' "${CODE_GLOBS[@]}"
section 'Bottom sheets / toasts / modals in use' "from ['\"](@gorhom/bottom-sheet|react-native-toast-message|react-native-modal|react-native-actions-sheet|burnt|sonner-native)['\"]" "${CODE_GLOBS[@]}"

printf '\n# 6. Insets\n'
section 'Safe-area usage (check left/right are handled)' '(useSafeAreaInsets|SafeAreaView|initialWindowMetrics)' "${CODE_GLOBS[@]}"
section 'Keyboard-dismiss press handlers (a screen-root Pressable steals gutter scrolls on Android)' 'onPress\s*[=:]\s*\{?\s*(\(\)\s*=>\s*)?Keyboard\.dismiss' "${CODE_GLOBS[@]}"

printf '\n# 7. Orientation and native config\n'
section 'Android manifest orientation / resizability / configChanges' '(screenOrientation|resizeableActivity|configChanges|maxAspectRatio|minAspectRatio)' --glob='AndroidManifest.xml'
section 'Android targetSdk' 'targetSdk(Version)?\s*[=:]?\s*[0-9]+' --glob='*.gradle' --glob='*.gradle.kts' --glob='gradle.properties'
section 'iOS orientation / full screen' '(UISupportedInterfaceOrientations|UIRequiresFullScreen)' --glob='Info.plist'
section 'Expo config orientation' '"(orientation|requireFullScreen)"' --glob='app.json' --glob='app.config.*'
section 'Runtime orientation locks' '(lockToPortrait|lockToLandscape|lockAsync|ScreenOrientation\.|react-native-orientation)' "${CODE_GLOBS[@]}"

printf '\n# Next: open each hit, classify it (real / harmless / needs device check), and write the report.\n'
