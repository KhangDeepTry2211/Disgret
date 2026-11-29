# Contract: Shared UI pieces (026)

Import: `import 'package:focus_app/widgets/ui/ui.dart';` (exports everything below plus
`GradientPillButton` and `GradientProgressBar`). All colours come from `Theme.of(context)` and
`AppTokens.of(context)`.

| Widget | Constructor (required → optional) | Behaviour |
|---|---|---|
| `GradientPillButton` | `label`, `onPressed` → `height` (72), `icon`, `trailingIcon`, `breathing`, `bubbles` | unchanged API; gradient g1→g2 135°, top highlight, glow; press 0.97/160 ms; disabled flat |
| `GlassPillButton` | `label`, `onPressed` → `icon`, `height` (48) | glass surface, edge, shadow; text colour onSurface; press 0.97 |
| `RoundIconButton` | `icon`, `tooltip`, `onPressed` → `variant` (`glass` / `primary` / `onDark`), `size` (44) | circle ≥ 44; `tooltip` is the semantics label |
| `GlassCard` | `child` → `padding` (16), `radius` (24), `onBlue` (false) | glass or on-blue card; blur only when `GlassScope.blurOf` |
| `GlassSurface` | `child`, `borderRadius` → `color`, `solid`, `edge`, `shadow` (true) | low-level glass layer used by the above; `solid` (or `color` over the page) when blur is off |
| `GlassScope` | `blur`, `child` | overrides the default (`AppGlass.blurByDefault`) |
| `SkyBackdrop` | `child` | page background + four soft blobs from tokens |
| `FloatingNavBar` | `selectedIndex`, `onDestinationSelected`, `destinations` (NavigationDestination widgets, may be wrapped for tour keys) | 64 high, at most 294 wide; selected tab in a 76 × 48 gradient pill (`ValueKey('tab-pill')`) gliding 240 ms; icons only; wraps NavigationBar so labels and the selected flag reach screen readers |
| `showAppBottomSheet` | `context`, `builder` | existing signature; opaque (white / #0F1B30, as on the boards), 32 top radius, 40 × 5 drag handle, 320 ms drawer ease in, 240 ms out; zero with disableAnimations |
| `Skeleton` | `child` | shimmer sweep 1.6 s linear over descendants; static when disableAnimations |
| `SkeletonBox` | → `width`, `height` (16), `radius` (pill) | bone colour from tokens |
| `Pressable` | `child`, `onTap` (null disables) | scale 0.97 on press, 160 ms `AppEasing.out` |
| `FadeScaleIn` | `child` → `delay` | 0.95 → 1 and 0 → 1 opacity, 280 ms `AppEasing.out`; end state at once when disabled |
