---
name: rn-foldable-support
description: Make a React Native app look and work right on foldables and large screens, Android and iOS. Galaxy Z Fold / Flip / TriFold, Pixel Fold, OPPO/Honor/vivo/Xiaomi foldables, Motorola Razr, Apple's foldable iPhone, tablets, iPad Split View and Samsung display zoom are all in scope. Use it to audit a whole app for large-screen problems, to fix a specific screen or module, or to test layouts across fold states on a device or emulator. Reach for it whenever someone says the app looks stretched, tiny, cropped, blurry or broken on a Fold/Flip/tablet/landscape, that the layout does not update after folding or rotating, that content runs edge to edge on a wide screen, that a bottom sheet/toast/carousel is the wrong width, or asks for "foldable support", "large screen support", "tablet layout", "landscape support" or "adaptive layout" in a React Native or Expo project, even if they don't name a specific device.
---

# React Native foldable and large-screen support

A foldable is not one screen. One device can be a narrow phone (outer display), a near-square
tablet (inner display, portrait), a wide tablet (inner display, landscape) and a tiny cover screen,
and it switches between them **while the app is running**. Display zoom and font size choices move
every one of those numbers again. The goal of this skill is that no screen looks broken in any of
those states, and that the phone experience stays exactly as it is today.

The work has three modes. Pick the one the request asks for; a full project usually runs
audit → fix → (optional) test.

| Mode | When | Output |
| --- | --- | --- |
| **Audit** | "Is the app ready for foldables?", "find what breaks on large screens" | A findings report, nothing changed |
| **Fix** | "Fix this screen / module / component on the Fold" | Code changes + verification |
| **Test** *(optional)* | Only when asked, or when a device/emulator is attached and the user agrees | Screenshot matrix + notes |

Before changing code, read the project's own conventions (contributor docs, lint rules, style
system, component library) and follow them. The patterns below describe *what* to achieve; express them in
the project's idiom (styled-components, StyleSheet, NativeWind, Tamagui, Restyle, …).

## The mental model

Think in **window size classes**, not devices. Width is in dp (Android) / pt (iOS), as returned by
`useWindowDimensions()`; never raw pixels.

| Class | Width | Typical states | Layout |
| --- | --- | --- | --- |
| Compact | < 600 | Phones, Fold outer display, Flip cover screen, foldable iPhone closed | Today's phone design, unchanged |
| Medium | 600–839 | Fold inner portrait, small tablets portrait, foldable iPhone open, iPad split view | Phone design in a centred column (max ~600), full-bleed backgrounds |
| Expanded | ≥ 840 | Fold inner landscape, TriFold, tablets, landscape | Same as medium; optionally two-pane for key screens |

Height matters too: a landscape inner display or a cover screen can be under 480 high, so anything
assuming "the whole form fits without scrolling" breaks there.

Real numbers per device family are in `references/device-matrix.md`. Treat them as starting points:
**measure the actual device** (zoom changes them), see `references/testing.md`.

## Why apps break on foldables (root causes)

Almost every symptom traces back to one of these. Name the cause in your findings, not just the symptom.

1. **Frozen dimensions.** `Dimensions.get('window')` read at module scope (constants files, style
   files, utils, third-party UI kits) captures the size at launch. Folding usually does *not*
   restart the Activity (when `configChanges` includes `screenSize|smallestScreenSize|screenLayout`),
   so the app keeps the old width forever. → Read size through `useWindowDimensions()` or a
   context fed by it.
2. **Uncapped linear scaling.** `size / designWidth * screenWidth` makes everything 2–3× bigger on an
   inner display. A hard "tablet" threshold that halves the scale creates a cliff (one dp wider and
   everything shrinks). → Scale against `min(windowWidth, SCALE_MAX_WIDTH)` and delete threshold hacks
   plus their compensations.
3. **Edge-to-edge content.** Inputs, buttons and lists stretched to 900 dp look broken. → A centred
   content column with a max width, while backgrounds and headers stay full-bleed.
4. **Fixed-ratio imagery.** Portrait-only backgrounds get cropped or leave gaps; bitmaps embedded in
   SVGs blur. → `cover` + edge colour, aspect-ratio boxes, true vectors, wide variants.
5. **Width-dependent components that never re-measure.** Pagers, carousels, tab views, story viewers,
   bottom sheets, toasts, popovers and swipe thresholds computed from the launch width.
6. **Insets ignored horizontally.** Cutouts, landscape safe areas and side-mounted status bars (seen on
   foldable-iPhone simulators) need left/right insets, not only top/bottom.
7. **Orientation locks that no longer hold.** From Android 16 (targetSdk 36), on displays with
   smallest width ≥ 600 dp the system ignores `screenOrientation`, `resizeableActivity=false` and
   aspect-ratio limits. A portrait-locked app *will* be shown in landscape on a Fold inner display.
   iPad and multi-window iOS behave similarly. Camera/SDK screens (KYC, QR, card scan) are the usual
   casualties.

## Mode: Audit

1. Run the searches in `references/audit-checks.md` from the app root with your code search tool.
   They list candidates grouped by root cause, including patch files for third-party libraries; they are a lead
   generator, not a verdict.
2. Open each hit and classify it: real problem / harmless (e.g. `Dimensions` read inside a function
   called on every render) / needs device check.
3. Look beyond the search: the theme or scaling function, the screen wrapper component, the header, the
   UI kit's sheet/toast/dialog/carousel, every `ImageBackground`, every horizontal `FlatList` with
   `pagingEnabled` or `snapToInterval`, every camera/vendor-SDK screen.
4. Check native config: `AndroidManifest.xml` (`screenOrientation`, `resizeableActivity`,
   `configChanges`, `targetSdkVersion`), `Info.plist` (`UISupportedInterfaceOrientations~ipad`,
   `UIRequiresFullScreen`), the Expo app config (`orientation`, `ios.requireFullScreen`).
5. Write the report: a table of finding · file:line · root cause (1–7) · impact (which size class
   breaks) · proposed fix · effort (S/M/L). Group by root cause, most impactful first, and end with a
   short phased plan (phase 1 "nothing broken", phase 2 imagery, phase 3 optional adaptive layouts).

Change no code in audit mode.

## Mode: Fix

Work from the foundation up; screen-level fixes are cheap once the foundation is right, and fragile
without it.

**Foundation (once per app)**, details and code in `references/fix-patterns.md`:

1. Reactive window size everywhere (`useWindowDimensions()` or a context fed by it), and module-level size constants removed.
2. Capped scaling (`SCALE_MAX_WIDTH` ≈ 430–440, `SCALE_MAX_HEIGHT` ≈ 930–960). Verify phones
   (360–430 dp) produce **identical** numbers before and after; that is the regression guard.
3. Content column: `MAX_CONTENT_WIDTH` (≈ 600) + `useContentWidth()` (inset-aware) +
   `useContentSideSpace()` + a `ContentColumn` component, wired into the shared Screen wrapper,
   including sticky/absolute footers.
4. Header and screen container: header pads by left/right insets and stays full width; the screen
   container stops adding its own horizontal inset padding so nothing doubles.
5. Shared overlay components: bottom sheet, toast, dialog, popover, snackbar get a max width and centre
   themselves; swipe-dismiss thresholds use the component width.
6. Width-dependent components re-measure: on width change, scroll pagers/carousels/tab views back to
   the current index.
7. Remove tablet/narrow-screen hacks and the compensations that were added for them (look for `* 2`,
   `* 0.5`, `isTablet ?`). They exist in pairs; remove both halves together.

**Per screen**, classify the layout first, then apply the matching pattern from
`references/fix-patterns.md`:

- *Form / vertical content* → constrained by the Screen wrapper; usually nothing to do.
- *Full-bleed hero or background* → background outside the column (`backgroundComponent`-style
  slot), content inside.
- *Feed with horizontal rails* → screen unconstrained; vertical blocks in `ContentColumn`;
  horizontal lists bleed to the edges with `sideSpace` added to their content padding so the first
  item lines up with the column.
- *Paging carousel / peeking carousel* → item width from content width; side inset from window
  width minus snap interval.
- *Grid* → column count from content width, not a constant.
- *Camera / vendor SDK* → verify landscape; if it cannot be made to work, document it and consider
  the platform's per-activity options (check current Android docs; Android 16 had a temporary
  opt-out that later releases remove).
- *Fixed-height, non-scrolling screens* → make them scroll; short landscape/cover screens will clip.

After each change: lint, typecheck, unit tests. If you touched the scale function, run the
phone-parity check. If a component library is patched locally, keep the patch minimal and
propose the same change upstream.

### Hard-won gotchas

- **A root `Pressable`/`TouchableWithoutFeedback` that dismisses the keyboard steals scrolls on
  Android.** The empty gutters beside a centred column stop scrolling (slow drags fail, flings work).
  Use a plain `View` with `onStartShouldSetResponder={() => Keyboard.isVisible()}` and
  `onResponderRelease={Keyboard.dismiss}`, and rely on `keyboardShouldPersistTaps="handled"` inside
  scroll views.
- **UI-kit config merges that only copy known keys.** A new option (e.g. `maxWidth`) is silently
  dropped unless the library's default config defines it (`maxWidth: Infinity`).
- **Fast Refresh after adding new `use…` calls** can show a "rendered more … than during the previous
  render" error. Do a full reload before you suspect your code.
- **`width: '100%'` + `maxWidth` + `alignSelf: 'center'`** is the column; `marginHorizontal: auto`
  is not reliable in RN.
- **Pagers keep `index × oldWidth` offsets** after a fold: the visible page shifts by a fraction.
  Re-scroll without animation when width changes.
- **Backgrounds behind the column**: if the column view owns the background colour, the gutters show
  the window colour; put colour on the full-width parent.

## Mode: Test (optional)

Only run this when the user asks or agrees; it drives a real device or emulator. Recipes are in
`references/testing.md`, including size and density presets that turn an ordinary Android device or
emulator into fold-like windows and a screenshot-matrix routine.

Safety rules that matter on a real, logged-in device:

- Before every tap or swipe sent from the computer, confirm the app is in the foreground (see
  `references/testing.md`). Taps landing in another app (a VPN client, the system app) are real
  actions.
- Do not tap destructive actions (logout, "forget me", delete) to "see what happens".
- Always reset the size and density overrides when done; a forgotten override confuses the user later.

Matrix to cover (minimum): phone · outer · inner portrait · inner landscape · one zoom extreme · one
large font scale. Check: column width, gutters scroll, sheets/toasts width, carousels after a live
fold/unfold, headers clear of cutouts/side status bars, images not cropped badly or blurred.

## Reporting

Keep reports short: what changed, what was verified and where (device/emulator/size), what is still
open. When the user needs a scope/effort write-up for non-technical readers, group states into the
three size classes (designers need three templates, not one per device) and list imagery separately
(which assets, how many variants, what sizes).
