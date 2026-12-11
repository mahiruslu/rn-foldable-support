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

From the Android debug bridge: read the window manager's physical size (px) and density (dpi),
including any active override, and the display service's "smallest app" / "largest app" sizes.

dp = px × 160 / density. Repeat folded, unfolded portrait, unfolded landscape, and at the smallest
and largest display zoom.

## Android without a foldable

The window manager's size and density overrides turn any Android phone or emulator into a fold-like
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

The size override takes pixels, so convert with the current density (use the override density if
one is set, else the physical one): px = dp × density / 160. Example: fold-inner at 420 dpi is
705 × 420 / 160 = 1234 by 930 × 420 / 160 = 1628, so override the size to 1234×1628. Lowering the
density override (for example to 360) emulates a smaller display zoom, which means more dp. When
several devices are attached, target each one by its serial.

For a screenshot matrix: apply each preset in turn, wait about 3 s for the layout to settle, capture
a screenshot named after the preset, and at the end **reset both the size and the density
overrides**. A forgotten override confuses the user later.

Emulator profiles in Android Studio's Device Manager: *Pixel Fold*, *Pixel 9 Pro Fold*,
*7.6" Fold-in with outer display*, *8" Fold-out*, *Resizable (Experimental)*. Fold/unfold from the
emulator toolbar or Extended controls → Virtual sensors (posture); recent emulator builds also accept
fold and unfold console commands.

## Driving input safely on a real device

Before every tap or swipe sent from the computer, read the activity manager's top resumed activity
and confirm it belongs to the app under test. If another app is on top (a VPN client, the launcher,
a permission dialog), the tap becomes a real action there. Never tap destructive actions (logout,
delete, "forget this device") while exploring. UI automation (Maestro, Detox) is fine on Android
emulators and devices; keep the same foreground check in mind.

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
- Foldable-iPhone simulators may expose several displays. The simulator control tool can screenshot
  one display at a time; list the display ids from its help output. The status bar can sit on a
  side, so check left/right insets.
- Automation tools have struggled with rotated multi-display simulators (taps not reaching the app).
  If taps don't land, fall back to screenshots plus manual interaction by the user.

## Report

One table: state (device/preset, zoom, font scale) · screens checked · result · notes. Attach or
list screenshot paths. Say plainly what was not verified (no device, one-shot UI like a first-run
tooltip that did not appear, vendor SDK screens).
