# Implementation Plan: New Look, Phase 1 — Design System

**Branch**: `feature/026-design-system` | **Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/026-design-system/spec.md`

## Summary

Replace the spec 025 navy palette and Plus Jakarta Sans with the redesign tokens
(`design/redesign-2026-11/tokens.json`) and Nunito, and add the shared UI pieces every later phase
needs: primary gradient button (`GradientPillButton`, restyled), glass button, 44 px round icon
button, glass card, floating three-tab bar, bottom sheet, skeleton and motion helpers. Glass uses
`BackdropFilter` on Android with a solid fallback on web and behind a build flag. Screens keep
their layout; they only pick up the new colours, font and radii through the theme.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter stable 3.47.x

**Primary Dependencies**: Riverpod 3, go_router, `material_ui` (Material 3). No new package.

**Storage**: none touched (no Hive change)

**Testing**: `flutter_test` widget tests (light and dark) for every shared piece; golden images for
the gallery compared on Windows only (see research R5); contrast unit tests in `brand_test.dart`.

**Target Platform**: Android (API 24+); web preview must run (`kIsWeb`, no blur)

**Project Type**: mobile app (single Flutter project)

**Performance Goals**: 60 fps tab bar and sheets on the Pixel emulator; at most three blurred
layers on screen at once (tab bar, one sheet, cards over the backdrop).

**Constraints**: offline fonts; no colour literals outside `app_theme.dart`; Kotlin, `colors.xml`,
logo, launcher and splash untouched (brand stays `#1C2469`).

**Scale/Scope**: 1 theme file, ~7 new widget files, 3 edited widgets, ~5 edited tests.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Scenario-driven | Spec names S1/S2/S3 and R2.2; no new screen, no second study entry, no feed mechanics. | Pass |
| II Local-first privacy | Fonts bundled, nothing fetched (`GoogleFonts.config.allowRuntimeFetching = false` stays); no network, no permission. | Pass |
| III Data integrity | No model, box or enum change. | Pass |
| IV Layered simplicity | Colours, fonts, radii, motion only in `app_theme.dart`; widgets read the theme; no Hive or MethodChannel in widgets; no new package. `kIsWeb` only decides the glass fallback. | Pass |
| V Verified changes | Widget tests light/dark for every piece, contrast tests, full suite, format and analyze run before each commit. No Kotlin change, so no native checklist. | Pass |
| VI Traceability | spec → plan → tasks; decomposition comments kept (`// 5.2 Design system`); `docs/architecture/design-system.md` updated. Decision "gradients and glass supersede the no-gradient rule" recorded in the spec and in the design-system doc (it is a visual rule, not an architecture/platform/data/privacy decision, so no ADR). | Pass |
| VII Agent collaboration | Dependents of the theme members listed below and re-checked after the change; edits outside scope (navy helpers in `today_screen`, `hold_to_start_button`) are value changes only. | Pass |

Post-design re-check: unchanged, all pass.

## Dependents checked (Principle VII)

`grep -rnE` over `lib test` on 2026-11-29 (no `graphify-out/` in this checkout):

- `AppColors.navy*`, `darkHeader*`, `darkButton*`, `onNavy`, `navyGlass*`, `headerGradientOf`,
  `buttonGradientOf`, `softShadowOf`: `today_screen.dart`, `navy_app_bar.dart`,
  `hold_to_start_button.dart`, `ripple_add_button.dart`, `streak_card.dart`, `clarity_card.dart`,
  `main_shell.dart`, `gradient_pill_button.dart`, `brand_test.dart`. Names are kept; values move
  to the new blues (research R2).
- `AppFonts` / Plus Jakarta Sans: `main.dart` (licence), `flutter_test_config.dart`,
  `brand_test.dart`, `pubspec.yaml`.
- `AppShell.*` and `'tab-pill'`: `main_shell.dart`, `today_fullscreen_test.dart`.
- `AppColors.dark*/light*` raw values: `brand_test.dart`, `widget_test.dart` (theme test).
- `showAppBottomSheet`: callers keep the same signature.

## Project Structure

### Documentation (this feature)

```text
specs/026-design-system/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/shared-widgets.md
├── checklists/requirements.md
└── tasks.md
```

### Source Code (repository root)

```text
assets/fonts/            Nunito-Variable.ttf + Nunito-OFL.txt (restored from f396210);
                         Plus Jakarta Sans removed
lib/theme/app_theme.dart AppColors (tokens), AppTokens ThemeExtension, AppRadius, AppGlass,
                         AppMotion/AppEasing, AppShell, text theme (Nunito 600/700/800)
lib/widgets/ui/          new shared pieces + barrel ui.dart
  glass.dart             GlassScope, GlassSurface, GlassCard, SkyBackdrop
  buttons.dart           GlassPillButton, RoundIconButton
  pressable.dart         Pressable (scale 0.97), FadeScaleIn (0.95 + fade)
  floating_nav_bar.dart  FloatingNavBar (3 icon tabs, gradient pill)
  skeleton.dart          Skeleton, SkeletonBox
lib/widgets/gradient_pill_button.dart   restyled, same API
lib/widgets/app_dialogs.dart            showAppBottomSheet: glass, 32 top, 320 ms drawer ease
lib/screens/main_shell.dart             uses FloatingNavBar
lib/main.dart                           Nunito licence
test/design_system_test.dart            widget tests light/dark
test/goldens/design_system_golden_test.dart  gallery goldens (Windows only)
test/brand_test.dart, test/flutter_test_config.dart  updated
docs/architecture/design-system.md      updated
```

**Structure Decision**: single Flutter project; shared pieces go in a new `lib/widgets/ui/` folder
with one barrel import so phase 2 screens use `import '../widgets/ui/ui.dart';`.

## Complexity Tracking

No violations.
