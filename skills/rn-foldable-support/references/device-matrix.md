# Device matrix

Widths are logical units as React Native sees them (`useWindowDimensions()`: dp on Android, pt on
iOS), portrait unless stated. They are **approximate**: display zoom, font size, firmware and
generation all move them. Measure the device you test on (see `testing.md`) and prefer size classes
over device checks in code.

## Size classes

| Class | Width | Height note |
| --- | --- | --- |
| Compact | < 600 | Cover screens and landscape phones can be < 480 high |
| Medium | 600–839 | Inner displays in portrait are close to square |
| Expanded | ≥ 840 | Inner displays in landscape, tri-folds, tablets |

These follow Android's window size classes; the same thresholds work on iOS.

## Android book-style foldables

| Device family | Outer display | Inner portrait | Inner landscape | Notes |
| --- | --- | --- | --- | --- |
| Samsung Galaxy Z Fold (recent generations) | ~475 (default zoom), ~555 at smallest zoom | ~700 | ~930–1090 | Measured on a Fold 8: outer 475×751 / inner 932×704 at default density; 555×876 / 1088×821 at density 360. No Activity restart on fold with standard RN `configChanges`. |
| Samsung Galaxy Z Fold Ultra / larger variants | measure | measure | measure | Same classes; widths differ from the base Fold, so do not hard-code either |
| Samsung Galaxy Z TriFold | Compact (folded) | Expanded (fully open) | Expanded | Behaves like a 10" tablet when open |
| Google Pixel Fold / Pixel 9–10 Pro Fold | ~410 | ~700–840 | ~840+ | Emulator profiles exist (see testing.md) |
| OPPO Find N, Honor Magic V, vivo X Fold, Xiaomi Mix Fold | ~380–420 | ~650–760 | ~840+ | Inner displays are near-square; landscape vs portrait differ little |
| Huawei Mate X / XT | — | — | — | HarmonyOS NEXT does not run RN Android builds; out of scope unless the project targets it |

## Android flip-style foldables

| Device family | Main display | Cover screen | Notes |
| --- | --- | --- | --- |
| Samsung Galaxy Z Flip | Compact phone (~412) | ~300–400, near-square | Apps run on the cover screen only when the user allows it; very short height, so everything must scroll |
| Motorola Razr / Razr+ | Compact phone | ~300–400, near-square | Full apps can run on the external display |

## iOS

| Device / mode | Width | Notes |
| --- | --- | --- |
| iPhone (all current sizes) | 375–440 | Compact |
| Apple foldable iPhone | Closed: compact. Open: medium/expanded | Measured on an Xcode simulator: inner ≈ 951×669 pt with the status bar as a vertical strip on the right (≈ 85 pt side inset). Re-measure on hardware. |
| iPad full screen | 744–1376 | Medium/expanded, both orientations |
| iPad Split View / Slide Over / Stage Manager | Arbitrary, ~320 upward | Any width can occur, including compact on a tablet; resizing is live |

## Display options that change the numbers

| Option | Effect |
| --- | --- |
| Samsung "Screen zoom" / Android "Display size" | Changes density, so the same panel reports a different dp width (e.g. 475 → 555 dp). Uncapped linear scaling then undoes the user's choice. |
| Font size (Android) / Dynamic Type (iOS) | Changes `fontScale`; text-based heights grow, so fixed heights clip |
| Landscape on phones | Compact width but very short height |
| Multi-window / split screen | Any width; always use the window, never the screen size |

## What to tell designers

Three templates cover every state: **compact** (today's design), **medium** (today's design in a
centred ~600 column, full-bleed backgrounds; designer reviews, does not redraw) and **expanded**
(same as medium, optionally two-pane for a few key screens). Each template should be checked at the
smallest and largest zoom and at a large font scale.
