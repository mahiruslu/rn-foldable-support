# rn-foldable-support

An [Agent Skill](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) that teaches
Claude how to make React Native apps work on foldables and large screens: Galaxy Z Fold / Flip /
TriFold, Pixel Fold and other Android foldables, Apple's foldable iPhone, tablets, iPad multitasking,
landscape and display-zoom settings.

It runs in three modes:

- **Audit**: scans the project and reports what will break on large screens, grouped by root cause
  (frozen dimensions, uncapped scaling, edge-to-edge content, imagery, width-dependent components,
  insets, orientation locks). Changes no code.
- **Fix**: applies the patterns screen by screen. The foundation is reactive, capped scaling, a
  centred content column with full-bleed backgrounds, horizontal insets, and shared overlays that
  respect max width. Then each screen gets the pattern for its layout type. Phones keep their exact
  current layout.
- **Test** *(optional)*: emulates fold states on any Android device or emulator with
  `wm size`/`wm density`, captures a screenshot matrix, and lists the manual checks for iOS.

## Install

Claude Code (personal):

```bash
git clone https://github.com/mahiruslu/rn-foldable-support ~/.claude/skills/rn-foldable-support
```

Claude Code (one project, shared with the team): clone or copy into `<project>/.claude/skills/`.

Claude.ai / Claude Desktop: zip the folder and upload it under Settings → Capabilities → Skills.

## Use

Just describe the problem; the skill triggers on foldable / large-screen / tablet / landscape
requests in a React Native or Expo project:

- "Audit this app for Galaxy Fold and tablet support."
- "The wallet screen is stretched edge to edge on the Fold inner display, fix it."
- "After unfolding, the onboarding carousel is stuck between two pages."
- "Test the home and login screens in all fold states on the attached phone."

## Contents

| Path | What |
| --- | --- |
| `SKILL.md` | Mental model, root causes, the three modes, gotchas |
| `references/fix-patterns.md` | Code patterns: scaling, content column, screen wrapper, rails, carousels, overlays, grids, images, native config, UI kits |
| `references/device-matrix.md` | Size classes and approximate widths per device family and setting |
| `references/testing.md` | Measuring, emulating, safe device input, iOS notes |
| `scripts/audit.sh` | Grep-based lead list grouped by root cause |
| `scripts/android-fold-emulate.sh` | Fold-state presets, density override, screenshot matrix, foreground check |

## Scripts

```bash
scripts/audit.sh path/to/app | less
scripts/android-fold-emulate.sh list
scripts/android-fold-emulate.sh matrix ./shots
scripts/android-fold-emulate.sh reset
```

Device widths in the presets and the matrix are approximate. Measure your devices and edit them.

## License

MIT, see [LICENSE](LICENSE).
