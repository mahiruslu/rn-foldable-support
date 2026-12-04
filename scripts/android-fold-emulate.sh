#!/usr/bin/env bash
# Emulates foldable / large-screen window sizes on any Android device or emulator via `wm size`.
# Presets are in dp and converted to px using the device's current density.
#
# Usage:
#   android-fold-emulate.sh list                 show presets
#   android-fold-emulate.sh <preset>             apply a preset (e.g. fold-outer)
#   android-fold-emulate.sh density <dpi>        override density (display zoom); `density reset` to undo
#   android-fold-emulate.sh shot <file.png>      screenshot
#   android-fold-emulate.sh matrix <dir> [wait]  apply every preset, screenshot each, then reset
#   android-fold-emulate.sh fg                   print the resumed (foreground) activity
#   android-fold-emulate.sh measure              print current size, density and dp
#   android-fold-emulate.sh reset                reset size and density overrides
#
# Set ANDROID_SERIAL to pick a device when several are attached.
# Widths are approximate; measure the real device you care about and edit PRESETS.

set -euo pipefail

PRESETS=(
  "phone:412x915"
  "flip-cover:360x380"
  "fold-outer:475x750"
  "fold-inner:705x930"
  "fold-inner-land:930x705"
  "tablet:800x1280"
  "tablet-land:1280x800"
)

adb_sh() { adb shell "$@" | tr -d '\r'; }

current_density() {
  local out
  out="$(adb_sh wm density)"
  if grep -q "Override" <<<"$out"; then
    awk '/Override/ {print $3}' <<<"$out"
  else
    awk '/Physical/ {print $3}' <<<"$out"
  fi
}

dp_to_px() { awk -v dp="$1" -v d="$2" 'BEGIN { printf "%d", dp * d / 160 + 0.5 }'; }

preset_dp() {
  local name="$1" entry
  for entry in "${PRESETS[@]}"; do
    if [ "${entry%%:*}" = "$name" ]; then
      echo "${entry#*:}"
      return 0
    fi
  done
  return 1
}

apply_preset() {
  local name="$1" dp density w h
  dp="$(preset_dp "$name")" || { echo "Unknown preset: $name (try: list)" >&2; exit 1; }
  density="$(current_density)"
  w="$(dp_to_px "${dp%x*}" "$density")"
  h="$(dp_to_px "${dp#*x}" "$density")"
  adb shell wm size "${w}x${h}"
  echo "$name: ${dp} dp -> ${w}x${h} px @ ${density} dpi"
}

foreground() {
  adb_sh dumpsys activity activities | grep -E "topResumedActivity|mResumedActivity|^ *ResumedActivity:|^ *Resumed:" | head -n 1 | sed 's/^ *//'
}

measure() {
  local size density w h
  size="$(adb_sh wm size | awk -F': ' '/Override/ {o=$2} /Physical/ {p=$2} END {print (o != "" ? o : p)}')"
  density="$(current_density)"
  w="${size%x*}"; h="${size#*x}"
  echo "size ${size} px, density ${density} dpi, ~$(awk -v v="$w" -v d="$density" 'BEGIN{printf "%d", v*160/d}')x$(awk -v v="$h" -v d="$density" 'BEGIN{printf "%d", v*160/d}') dp (window is smaller by system bars)"
}

screenshot() { adb exec-out screencap -p > "$1"; echo "saved $1"; }

matrix() {
  local dir="$1" wait="${2:-3}" entry name
  mkdir -p "$dir"
  for entry in "${PRESETS[@]}"; do
    name="${entry%%:*}"
    apply_preset "$name"
    sleep "$wait"
    screenshot "$dir/$name.png"
  done
  adb shell wm size reset
  echo "size reset"
}

cmd="${1:-list}"
case "$cmd" in
  list) printf '%s\n' "${PRESETS[@]}" | tr ':' '\t' ;;
  density)
    [ "${2:-}" = "reset" ] && { adb shell wm density reset; exit 0; }
    adb shell wm density "${2:?dpi required}" ;;
  shot) screenshot "${2:?file required}" ;;
  matrix) matrix "${2:?dir required}" "${3:-3}" ;;
  fg) foreground ;;
  measure) measure ;;
  reset) adb shell wm size reset; adb shell wm density reset; echo "size and density reset" ;;
  *) apply_preset "$cmd" ;;
esac
