# Testing on devices and emulators

Testing is optional in this skill: run it when the user asks or agrees, because it drives a real
device. Phones must look exactly as before, so always include one ordinary phone in the matrix.

## Measure first

In-app (most reliable, includes insets):

```ts
const { width, height, scale, fontScale } = useWindowDimensions();
const insets = useSafeAreaInsets();
console.log('[window]', { width, height, scale, fontScale, insets });
```

Android shell:

```bash
adb shell wm size                     # physical px (+ override, if any)
adb shell wm density                  # physical dpi (+ override)
adb shell dumpsys display | grep -iE "smallest app|largest app"
```

dp = px × 160 / density. Repeat folded, unfolded portrait, unfolded landscape, and at the smallest
and largest display zoom.

## Android without a foldable

`adb shell wm size` / `wm density` overrides turn any Android phone or emulator into a fold-like
window. A size override changes the window like a fold does (no Activity restart with standard RN
`configChanges`), so it exercises the reactive code paths. It does not reproduce hinge postures or
the cover-screen launcher rules.

Presets (dp, approximate; edit them to match the devices you care about):

| Preset | Width × height (dp) |
| --- | --- |
| phone | 412 × 915 |
| flip-cover | 360 × 380 |
| fold-outer | 475 × 750 |
| fold-inner | 705 × 930 |
| fold-inner-land | 930 × 705 |
| tablet | 800 × 1280 |
| tablet-land | 1280 × 800 |

`wm size` takes pixels, so convert with the current density: px = dp × density / 160. When several
devices are attached, add `-s <serial>` (from `adb devices`) to each `adb` command:

```bash
adb shell wm density                      # use the Override value if present, else Physical
adb shell wm size 1234x1628               # e.g. fold-inner at 420 dpi: 705×420/160 = 1234, 930×420/160 = 1628
adb shell wm density 360                  # emulate a smaller display zoom (more dp)
adb exec-out screencap -p > fold-inner.png
adb shell wm size reset && adb shell wm density reset   # always finish with this
```

For a screenshot matrix, apply each preset in turn, wait ~3 s for the layout to settle, capture,
and reset at the end. Name files after the preset.

Emulator profiles in Android Studio's Device Manager: *Pixel Fold*, *Pixel 9 Pro Fold*,
*7.6" Fold-in with outer display*, *8" Fold-out*, *Resizable (Experimental)*. Fold/unfold from the
emulator toolbar or Extended controls → Virtual sensors (posture); recent emulator builds also accept
`adb emu fold` / `adb emu unfold`.

## Driving input safely on a real device

```bash
adb shell dumpsys activity activities | grep -E "topResumedActivity|ResumedActivity:|Resumed:" | head -n 1
```

Check it before every `adb shell input tap|swipe`: if another app is on top (a VPN client, the
launcher, a permission dialog), the tap becomes a real action there. Never tap destructive actions
(logout, delete, "forget this device") while exploring. UI automation (Maestro, Detox) is fine on
Android emulators and devices; keep the same foreground check in mind.

What to exercise in each state:

- Open the screen, then **fold/unfold or rotate while it is open**: the layout must update without
  a restart, pagers keep their page, sheets re-centre.
- Drag slowly in the empty gutters beside the column: the screen must scroll.
- Open the keyboard in a form, tap outside: it closes; scrolling still works.
- Open a bottom sheet, toast, dialog, popover: width capped, centred.
- Short heights (landscape, cover screen): everything reachable by scrolling, footers not covering
  inputs.

## iOS

- iPad simulators: rotate (⌘←/⌘→) and use Split View / Stage Manager to get arbitrary widths.
- Foldable-iPhone simulators may expose several displays. Screenshot a specific one with
  `xcrun simctl io <udid> screenshot --display=<id> out.png` (see `--help` for ids). The status bar
  can sit on a side, so check left/right insets.
- Automation tools have struggled with rotated multi-display simulators (taps not reaching the app).
  If taps don't land, fall back to screenshots plus manual interaction by the user.

## Report

One table: state (device/preset, zoom, font scale) · screens checked · result · notes. Attach or
list screenshot paths. Say plainly what was not verified (no device, one-shot UI like a first-run
tooltip that did not appear, vendor SDK screens).
