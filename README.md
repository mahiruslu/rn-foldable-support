<div align="center">

# 📱 rn-foldable-support

**A Claude skill that makes React Native apps look right on foldables, tablets and every screen in between.**

Galaxy Z Fold · Galaxy Z Flip · Galaxy Z TriFold · Pixel Fold · OPPO / Honor / vivo / Xiaomi foldables · Motorola Razr · foldable iPhone · iPad · landscape · display zoom

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
![React Native](https://img.shields.io/badge/React%20Native-supported-61dafb?logo=react&logoColor=white)
![Expo](https://img.shields.io/badge/Expo-supported-000020?logo=expo&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS-lightgrey)
[![Agent Skill](https://img.shields.io/badge/Claude-Agent%20Skill-d97757)](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview)

</div>

---

## Why

A foldable is not one screen. The same phone is a narrow handset when closed, a near-square tablet
when opened, a wide tablet when rotated, and it switches **while your app is running**. Display zoom
and font size move every number again.

Most React Native apps were built for one width, and they break in the same few ways:

| Symptom on a Fold / tablet | Usual root cause |
| --- | --- |
| Layout does not change after folding or rotating | `Dimensions.get` read once at import time |
| Everything is huge, or suddenly tiny past some width | Uncapped linear scaling, or a "tablet" ×0.5 hack |
| Inputs and buttons stretched edge to edge | No max content width |
| Backgrounds cropped, gapped or blurry | Portrait-only artwork, bitmaps inside SVGs |
| Carousel stuck between two pages after unfolding | Pager offsets computed from the old width |
| Bottom sheet / toast spans 1000 dp | Overlay components without a max width |
| Header under a cutout or side status bar | Left/right safe-area insets ignored |
| App shows up in landscape despite a portrait lock | Android 16 ignores orientation locks on large screens |

This skill gives Claude the mental model, the root causes, the fix patterns and the test recipes, so
it can audit your app, fix it screen by screen, and verify it, **without changing how phones look**.

## What it does

| Mode | Ask Claude something like | You get |
| --- | --- | --- |
| 🔍 **Audit** | "Audit this app for foldable and tablet support." | A findings report grouped by root cause, with file:line, impact and effort. No code changes. |
| 🛠 **Fix** | "The checkout screen is stretched on the Fold inner display, fix it." | The shared foundation (reactive capped scaling, centred content column, insets, overlay widths), then per-screen fixes matched to the layout type. Phones stay pixel-identical. |
| 🧪 **Test** *(optional)* | "Test login and home in every fold state on the attached phone." | Fold-state emulation on any Android device or emulator, a screenshot matrix and a checklist. iOS simulator notes included. |

### The model it works with

```
 width (dp/pt)   0 ────────── 600 ────────── 840 ──────────────▶
                 │  Compact    │   Medium    │   Expanded
                 │  phones,    │  Fold inner │  Fold inner landscape,
                 │  Fold outer,│  portrait,  │  TriFold, tablets
                 │  Flip cover │  iPad split │
 layout          │  as today   │  centred ~600 column, full-bleed backgrounds
                 │             │             │  (+ optional two-pane)
```

Three templates cover every device, so designers draw three layouts, not one per phone.

## Install

### Claude Code (recommended)

```text
/plugin install rn-foldable-support --marketplace mahiruslu/rn-foldable-support
```

On older Claude Code versions, add the marketplace first, then install:

```text
/plugin marketplace add mahiruslu/rn-foldable-support
/plugin install rn-foldable-support@mahiruslu
```

<details>
<summary>Manual install (personal or per-project skill)</summary>

```bash
# personal: available in every project
git clone https://github.com/mahiruslu/rn-foldable-support ~/.claude/skills/rn-foldable-support

# project: shared with your team through the repo
git clone https://github.com/mahiruslu/rn-foldable-support .claude/skills/rn-foldable-support
```

</details>

### Claude.ai / Claude Desktop

1. Build the zip (the folder must be at the root of the archive):
   ```bash
   git clone https://github.com/mahiruslu/rn-foldable-support
   zip -r rn-foldable-support.zip rn-foldable-support -x 'rn-foldable-support/.git/*'
   ```
2. **Customize → Skills → + → Create skill → Upload a skill**, and pick the zip.
   On individual plans, enable code execution under **Settings → Capabilities** first.

### Other agents

The skill is a plain `SKILL.md` folder, so cross-agent installers such as
[`npx skills`](https://github.com/vercel-labs/skills) can install it too:

```bash
npx skills add mahiruslu/rn-foldable-support
```

## Use

No command needed. Describe the problem in a React Native or Expo project and Claude picks the skill up:

- "Audit this app for Galaxy Fold and tablet support."
- "The wallet screen is stretched edge to edge on the Fold inner display, fix it."
- "After unfolding, the onboarding carousel is stuck between two pages."
- "Test the home and login screens in all fold states on the attached phone."

## Scripts

Both scripts work without Claude too.

**`scripts/audit.sh`**: a fast, grep-based lead list grouped by root cause. It also scans
`patch-package` patches, where UI-kit scaling hacks like to hide.

```bash
scripts/audit.sh path/to/app | less
```

```text
# 1. Frozen dimensions
## Dimensions.get (frozen if read at module scope or cached) (2)
./src/theme/metrics.ts:3:const { width, height } = Dimensions.get('window');
./src/utils/device.ts:12:export const { width: screenWidth } = Dimensions.get('window');
# 2. Scaling and tablet hacks
## Suspicious ×2 / ×0.5 compensations (2)
./patches/ui-kit+1.0.0.patch:50:+  size / designWidth * screenWidth * (screenWidth >= 450 ? 0.5 : 1)
./src/screens/Onboarding.tsx:68:  width: normalize(390 * (isTablet ? 2 : 1)),
...
```

**`scripts/android-fold-emulate.sh`**: turns any Android phone or emulator into a "foldable" with
`wm size` / `wm density` presets.

```bash
scripts/android-fold-emulate.sh list              # phone, flip-cover, fold-outer, fold-inner, fold-inner-land, tablet…
scripts/android-fold-emulate.sh fold-inner        # apply one preset
scripts/android-fold-emulate.sh matrix ./shots    # every preset + a screenshot of each, then reset
scripts/android-fold-emulate.sh fg                # which app is in the foreground (check before tapping!)
scripts/android-fold-emulate.sh reset
```

## What's inside

```
rn-foldable-support/
├── .claude-plugin/                # plugin + marketplace manifests for /plugin install
├── SKILL.md                      # mental model, 7 root causes, the three modes, hard-won gotchas
├── references/
│   ├── fix-patterns.md           # scaling, content column, screen wrapper, rails, carousels,
│   │                             # overlays, grids, images, native config, UI kits
│   ├── device-matrix.md          # size classes and approximate widths per device family
│   └── testing.md                # measuring, emulating, safe device input, iOS notes
└── scripts/
    ├── audit.sh
    └── android-fold-emulate.sh
```

## Principles

- **Phones first.** Every change keeps 360–430 dp phones pixel-identical; the scale function gets a
  parity test.
- **Size classes, not device checks.** No `if (isGalaxyFold)`; widths come from `useWindowDimensions()`.
- **Measure, don't assume.** Device widths in the docs are approximate; zoom changes them. Measure
  the device you test on.
- **Your conventions win.** The skill reads your project's rules (CLAUDE.md, lint, style system) and
  expresses the patterns in your idiom: StyleSheet, styled-components, NativeWind, Tamagui, Restyle.
- **Safe on real devices.** Foreground checks before any `adb` input, no destructive taps, always
  reset overrides.

## Contributing

Issues and PRs are welcome, especially measured widths from devices not listed in
[`references/device-matrix.md`](references/device-matrix.md) (device, Android/iOS version, zoom level,
outer / inner portrait / inner landscape in dp).

## License

[MIT](LICENSE) © Mahir Uslu
