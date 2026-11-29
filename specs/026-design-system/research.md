# Research: Design System (026)

## R1 Token access: ColorScheme + ThemeExtension

- **Decision**: map tokens to the Material `ColorScheme` where a role exists (primary, secondary =
  primaryText, tertiary = accent, surface = bg, onSurfaceVariant = muted, outline = line2) and put
  the rest (glass surface, nav surface, edge line, tint, on-blue card, gradient g1/g2, glow, sky,
  blobs, skeleton bone) in a `ThemeExtension` `AppTokens` with a light and a dark instance, read by
  `AppTokens.of(context)`. Raw values stay as `static const` in `AppColors`.
- **Rationale**: Material widgets (dialogs, inputs, chips) keep working from the scheme; the glass
  tokens have no Material role. A ThemeExtension switches with the theme and lerps.
- **Alternatives**: `isDark ? a : b` helpers everywhere (spec 025 style) — more branching in each
  widget; a Riverpod provider — widgets would need `ref` for colours.

## R2 Keep the navy helper names

- **Decision**: keep `navyDeep`, `navy`, `headerGradientOf`, `buttonGradientOf`, `softShadowOf`,
  `onNavy`, `navyGlass*`; change their values to the redesign's night sky (#0A2A6B → #123F8F, dark
  #06122B → #0C3278) and button gradient (g1 → g2, 135°). Phase 2 renames them when it restyles the
  header screens.
- **Rationale**: the lead asked for phase 1 to be foundation only; renaming touches screen files.

## R3 Glass fallback

- **Decision**: `GlassScope` inherited widget decides `blur`. Default: `AppGlass.blurByDefault` =
  `!kIsWeb && !bool.fromEnvironment('DISGRET_SOLID_GLASS')`. Weak emulator: run with
  `--dart-define=DISGRET_SOLID_GLASS=true`. Fallback colour = the glass colour composited over the
  page background (light surface `#F6F9FD`, nav `#F8FAFD`; dark surface `#0E1726`, nav `#0C131F`),
  pre-computed constants.
- **Rationale**: one flag, explainable in the report; no settings UI in phase 1; tests can force
  either mode with `GlassScope`.
- **Alternatives**: auto-detect slow frames (complex, flaky); in-app toggle (new UI, out of scope).
- Blur sigma: CSS `blur(18px)` ≈ Flutter sigma 9 (CSS radius ≈ 2σ). `saturate(160%)` is approximated
  by the tinted surface; a ColorFilter saturation pass costs another layer and is skipped.

## R4 Motion (Emil rules from HANDOFF)

- **Decision**: `AppEasing.out = Cubic(0.23, 1, 0.32, 1)`, `inOut = Cubic(0.77, 0, 0.175, 1)`,
  `drawer = Cubic(0.32, 0.72, 0, 1)`; `AppMotion.press` 160 ms, `AppMotion.sheet` 320 ms (exit
  240 ms, faster than enter), `AppMotion.tabPill` 240 ms inOut. `AppMotion.of(context, d)` returns
  `Duration.zero` when `MediaQuery.disableAnimationsOf(context)`. Only `Transform.scale`, translate
  and `Opacity` animate. Entrances start at 0.95 + opacity 0.
- The skeleton shimmer is a linear 1.6 s sweep (constant motion → linear), off with
  disableAnimations. The tab pill is used tens of times a day, so 240 ms, no bounce.
- `AppMotion.press` was 70 ms (spec 003); now 160 ms per HANDOFF. `HoldToStartButton` and the
  ripple button read the same token; acceptable.

## R5 Golden tests and CI

- **Decision**: gallery goldens in `test/goldens/` run only when `Platform.isWindows`
  (`skip:` otherwise); CI (ubuntu) runs the property widget tests that assert the same tokens,
  sizes, semantics and fallback in light and dark.
- **Rationale**: Skia text rasterising differs between Windows and Linux; cross-OS goldens fail
  spuriously. The developer machine is Windows.

## R6 Font

- **Decision**: restore `Nunito-Variable.ttf` and `Nunito-OFL.txt` from commit `f396210` (Google
  Fonts, OFL, wght 200–1000, Vietnamese). Weights through `FontVariation.weight`: headings 800,
  titles/labels 700, body 600. Remove Plus Jakarta Sans files and the pubspec entry.
- **Alternatives**: static TTFs per weight (three files, larger); `google_fonts` runtime fetch
  (forbidden, offline).

## R7 Contrast

- Light accent `#1E9BD7` is used for rings and progress; it is checked at ≥ 3:1 against the light
  page in `brand_test.dart`. If it fails against the solid card colour the test documents the pair
  that is used (ring on page/backdrop). Text roles (text, muted, primaryText, onPrimary on g1/g2)
  must reach 4.5:1.
