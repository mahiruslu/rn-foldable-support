# Fix patterns

Code is written in plain React Native + `StyleSheet` so it ports to any style system. Adapt names,
folders and conventions to the host project.

## Contents

1. Constants
2. Reactive, capped scaling
3. Content width helpers and `ContentColumn`
4. Screen wrapper (column, footer, keyboard-safe root)
5. Header and horizontal insets
6. Feed with horizontal rails
7. Carousels, pagers, tab views
8. Overlays: bottom sheet, toast, dialog, popover
9. Grids
10. Images and backgrounds
11. Orientation and native config
12. Third-party UI kits

---

## 1. Constants

```ts
export const DESIGN_WIDTH = 390;
export const DESIGN_HEIGHT = 844;
export const SCALE_MAX_WIDTH = 440;
export const SCALE_MAX_HEIGHT = 956;
export const MAX_CONTENT_WIDTH = 600;
export const WINDOW_MEDIUM_MIN = 600;
export const WINDOW_EXPANDED_MIN = 840;
```

`SCALE_MAX_*` just above the largest phone you support keeps phones pixel-identical and stops growth
beyond. `MAX_CONTENT_WIDTH` ≈ 600 keeps form fields and text at a readable line length.

## 2. Reactive, capped scaling

Before (frozen and uncapped):

```ts
const { width } = Dimensions.get('window');
export const normalize = (size: number) => (size / DESIGN_WIDTH) * width;
```

After:

```ts
const getScaleBase = (windowSize: number, maxSize: number) => Math.min(windowSize, maxSize);

export const getNormalizeSize =
  (windowWidth: number, fontScale: number) =>
  (size: number, includeFontScaling = false) => {
    const scaled = (size / DESIGN_WIDTH) * getScaleBase(windowWidth, SCALE_MAX_WIDTH);
    const withFont = includeFontScaling ? scaled * fontScale : scaled;

    return Math.round(PixelRatio.roundToNearestPixel(withFont));
  };

export const useNormalizeSize = () => {
  const { width, fontScale } = useWindowDimensions();

  return useMemo(() => getNormalizeSize(width, fontScale), [width, fontScale]);
};
```

If the theme exposes `normalizeSize` (styled-components / Restyle / Tamagui themes), build the theme
from `useWindowDimensions()` in the provider and include `width`, `height` and `fontScale` in the memo
dependencies; every styled component then re-renders on fold.

**Phone-parity test**: table-test the function for 360, 375, 390, 393, 412 and 430 dp against the old
implementation; the outputs must match exactly. Add the measured outer/inner widths as extra rows
that assert the cap.

Remove "tablet" thresholds (`width >= 450 ? 0.5 : 1`), and search for their compensations
(`* 2`, `isTablet ? x * 2 : x`) in the same change.

## 3. Content width helpers and `ContentColumn`

```ts
export const useContentWidth = () => {
  const { width } = useWindowDimensions();
  const { left, right } = useSafeAreaInsets();
  const horizontalInset = Math.max(left, right);

  return Math.min(width - horizontalInset * 2, MAX_CONTENT_WIDTH);
};

export const useContentSideSpace = () => {
  const { width } = useWindowDimensions();

  return (width - useContentWidth()) / 2;
};

export const getContentColumnStyle = (contentWidth: number) =>
  ({ width: '100%', maxWidth: contentWidth, alignSelf: 'center' }) as const;

export const ContentColumn = ({ style, ...props }: ViewProps) => {
  const contentWidth = useContentWidth();

  return <View style={[getContentColumnStyle(contentWidth), style]} {...props} />;
};
```

Using the larger inset on both sides keeps the column visually centred when only one side has a
cutout or a side status bar.

## 4. Screen wrapper

Constrain the content inside the shared `Screen` component so every screen gets it for free, with an
opt-out for screens that manage their own layout:

```tsx
type ScreenProps = {
  isContentWidthConstrained?: boolean;
  backgroundComponent?: ReactNode;
  footer?: ReactNode;
};

const Screen = ({ isContentWidthConstrained = true, backgroundComponent, footer, children }) => {
  const contentWidth = useContentWidth();
  const columnStyle = isContentWidthConstrained ? getContentColumnStyle(contentWidth) : undefined;

  return (
    <View style={styles.root} onStartShouldSetResponder={isKeyboardVisible} onResponderRelease={Keyboard.dismiss}>
      {backgroundComponent}
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={[styles.content, columnStyle]}
      >
        {children}
      </ScrollView>
      {footer && <View style={[styles.footer]}><View style={getContentColumnStyle(contentWidth)}>{footer}</View></View>}
    </View>
  );
};

const isKeyboardVisible = () => Keyboard.isVisible();
```

- `contentContainerStyle` carries the column, so the **ScrollView itself stays full width** and the
  gutters scroll.
- The root must not be a `Pressable`/`TouchableWithoutFeedback`; see the gotcha in SKILL.md.
- Absolute/sticky footers: full-width outer view (background, keyboard handling), column inside.
- Full-bleed backgrounds go in `backgroundComponent` (absolute fill), never inside the column.

## 5. Header and horizontal insets

```tsx
const { left, right } = useSafeAreaInsets();
<View style={[styles.header, { paddingLeft: left, paddingRight: right }]}>…</View>
```

Then remove left/right inset padding from the screen container so it does not double. On a phone in
portrait both insets are 0 and nothing changes.

## 6. Feed with horizontal rails

```tsx
<Screen isContentWidthConstrained={false}>
  <ContentColumn><SectionHeader title="Popular" /></ContentColumn>
  <FlatList
    horizontal
    data={items}
    contentContainerStyle={{ paddingHorizontal: BASE_PADDING + sideSpace }}
    …
  />
  <ContentColumn><CategoryGrid /></ContentColumn>
</Screen>
```

`sideSpace = useContentSideSpace()`. The rail bleeds to the screen edges (it looks intentional, and
the user can scroll it from the gutters) while its first item lines up with the column. Chips rows and
`scrollToIndex` offsets need the same `sideSpace`.

## 7. Carousels, pagers, tab views

- Item width from `useContentWidth()` (or the measured container width via `onLayout`), never from a
  module constant.
- Peeking/snap carousels: `snapInterval = itemWidth + gap`; side inset =
  `(windowWidth - snapInterval) / 2` so the active item stays centred at any width.
- On width change, restore the position:

```ts
const listRef = useRef<FlatList>(null);
useEffect(() => {
  listRef.current?.scrollToOffset({ offset: index * pageWidth, animated: false });
}, [pageWidth]);
```

- `getItemLayout` must use the current width.

## 8. Overlays

| Component | Fix |
| --- | --- |
| Bottom sheet | `maxWidth` = `MAX_CONTENT_WIDTH`; centre with `marginHorizontal: (windowWidth - sheetWidth) / 2` (gorhom: `style` / `containerStyle`, or `detached` with horizontal margin) |
| Toast / snackbar | Same max width; swipe-to-dismiss threshold = `min(windowWidth, maxWidth) × ratio`, exit distance from the toast width |
| Dialog / modal | Max width (≈ 400–480 is better than 600 for dialogs); size from `useWindowDimensions`, not `Dimensions.get` |
| Popover / tooltip | Available-space maths from current window width/height |
| Story / full-screen viewer | Item width from `useWindowDimensions`; re-scroll on change |

## 9. Grids

```ts
const columns = Math.max(MIN_COLUMNS, Math.floor((contentWidth + gap) / (MIN_TILE_WIDTH + gap)));
```

Pass `key={columns}` to `FlatList` when `numColumns` changes (it cannot change on the fly).

## 10. Images and backgrounds

- Hero/background images: `resizeMode="cover"`, a container `backgroundColor` matching the image edge,
  and an `aspectRatio` box rather than fixed height.
- Portrait-only full-screen artwork: either design it to extend (subject centred, plain or gradient
  edges) or ship a wide variant chosen by aspect ratio.
- SVGs with embedded bitmaps (an `<image>` element holding base64 PNG/JPEG data) blur on large
  screens and are heavy; ask for true vectors. Finding them is covered in `audit-checks.md`.
- Remote images (CMS/backend): define a safe area (important content in the middle ~60%) and, if
  needed, a second URL for wide layouts.
- Splash screens that are logo-only need no change.

Delivery spec to hand designers: vector where possible; otherwise two ratios, portrait ~9:19.5
(e.g. 1290×2796) and wide ~4:3 (e.g. 2400×1800), with important content inside a centred safe area.

## 11. Orientation and native config

Android `AndroidManifest.xml`:

- `android:configChanges` should include `screenSize|smallestScreenSize|screenLayout|orientation` so
  fold/unfold does not recreate the Activity (RN templates already do).
- `screenOrientation="portrait"` is ignored on sw ≥ 600 dp from Android 16 (targetSdk 36). Either
  support landscape there, or lock only on compact screens at runtime (e.g. with an orientation
  library, deciding by smallest width). Check the current Android docs for any temporary opt-out
  property and its expiry before relying on it.

iOS `Info.plist`:

- `UISupportedInterfaceOrientations~ipad` with all four orientations, or `UIRequiresFullScreen` if
  you deliberately opt out of multitasking (then Split View widths won't occur).
- Expo: `orientation` and `ios.requireFullScreen` in the app config.

Camera / vendor SDK screens: test landscape explicitly. Native SDK views often assume portrait; if
the vendor can't support it, record it as a known limitation and escalate.

## 12. Third-party UI kits

UI kits often read `Dimensions.get` at import time. Options, in order of preference:

1. Upstream fix (PR) that takes dimensions from `useWindowDimensions` and adds optional caps
   (`maxWidth`, `MAX_WIDTH`/`MAX_HEIGHT` for scaling) with defaults that keep old behaviour.
2. Meanwhile patch the built output (and `.d.ts`) in the project's patches folder, keeping the patch minimal and identical
   to the PR.
3. Wrap the component and pass explicit widths if the kit allows it.

If the kit merges config by copying only keys present in its defaults, give every new option a
default (`maxWidth: Infinity`), otherwise app config is silently ignored.
