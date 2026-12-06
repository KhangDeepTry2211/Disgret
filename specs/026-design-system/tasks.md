---
description: "Task list for 026 design system"
---

# Tasks: New Look, Phase 1 — Design System

**Input**: `specs/026-design-system/` (plan.md, spec.md, research.md, data-model.md,
contracts/shared-widgets.md, quickstart.md)

**Tests**: requested by the lead ("widget test hoặc golden test cho sáng/tối của các widget dùng
chung") and required by constitution V.

## Phase 1: Setup

- [x] T001 Restore `assets/fonts/Nunito-Variable.ttf` and `Nunito-OFL.txt` from commit `f396210`, delete `assets/fonts/PlusJakartaSans-*`, declare the `Nunito` family in `pubspec.yaml` (research R6)
- [x] T002 Commit `design/redesign-2026-11/HANDOFF.md`, `tokens.json`, `PROMPTS.md`, `mascots/*.svg`, `mascots/meta.json` (not `screens/` nor the zips) so the spec's sources are in git

## Phase 2: Foundational (blocks every story)

- [x] T003 In `lib/theme/app_theme.dart`: token colours in `AppColors` (light/dark raw values from `tokens.json`, solid glass fallbacks), `AppTokens` ThemeExtension with light/dark instances and `of(context)` (data-model.md `AppTokens.*`, `SkyBlob.*`), navy helper names kept with new values (research R2), `ColorScheme` mapping (research R1), heat maps from tokens
- [x] T004 In `lib/theme/app_theme.dart`: `AppFonts` = Nunito; text theme weights 800/700/600 via `FontVariation.weight`; `AppRadius.card` 24, `sheetTop` 32; `AppGlass` (sigma 9, `blurByDefault`, `DISGRET_SOLID_GLASS`); `AppEasing` curves and `AppMotion.press` 160 ms, `sheet` 320 ms, `sheetExit` 240 ms, `tabPill` 240 ms, `shimmer` 1.6 s, `of(context, d)` (research R3, R4); `AppShell` sizes 64/76×48/64×48/inset 48
- [x] T005 Update `lib/main.dart` licence entry and `test/flutter_test_config.dart` font loading to Nunito
- [x] T006 Update `test/brand_test.dart`: contrast pairs for the new palette (text, muted, primaryText, white on g1/g2 and on the night sky) and Nunito weights 800/700/600 (FR-008, research R7)

**Checkpoint**: format, analyze, full test suite green.

## Phase 3: User Story 1 — new palette and font everywhere (P1) 🎯 MVP

**Independent test**: theme test in `test/widget_test.dart` reads the new background/surface in dark
mode; all existing tests pass.

- [x] T007 [US1] Fix existing tests that pin old raw colours (`test/widget_test.dart` theme test) and any layout assertions that move with Nunito/radius changes; no behaviour changes
- [x] T008 [US1] Run the full suite; note in the commit any screen-level value-only edits outside scope

## Phase 4: User Story 2 — shared pieces (P1)

**Independent test**: `test/design_system_test.dart` renders every piece in light and dark.

- [x] T009 [P] [US2] `lib/widgets/ui/pressable.dart`: `Pressable` (0.97, 160 ms, `AppEasing.out`) and `FadeScaleIn` (0.95 + fade) per contracts/shared-widgets.md
- [x] T010 [P] [US2] `lib/widgets/ui/glass.dart`: `GlassScope`, `GlassSurface`, `GlassCard` (glass / onBlue), `SkyBackdrop`
- [x] T011 [US2] `lib/widgets/ui/buttons.dart`: `GlassPillButton`, `RoundIconButton` (glass / primary / onDark, ≥ 44, tooltip as label)
- [x] T012 [US2] Restyle `lib/widgets/gradient_pill_button.dart` (gradient g1→g2 135°, top highlight, glow, press via token) keeping its API
- [x] T013 [US2] `lib/widgets/ui/floating_nav_bar.dart`: `FloatingNavBar` with `ValueKey('tab-pill')`, selected semantics; use it from `lib/screens/main_shell.dart` (keep tour keys and running-session banner)
- [x] T014 [US2] `showAppBottomSheet` in `lib/widgets/app_dialogs.dart`: opaque sheet (boards), 32 top radius, drag handle, `AnimationStyle` 320/240 ms drawer ease, zero when animations are removed; same signature
- [x] T015 [P] [US2] `lib/widgets/ui/skeleton.dart`: `Skeleton` shimmer + `SkeletonBox`
- [x] T016 [US2] Barrel `lib/widgets/ui/ui.dart` exporting all pieces plus `GradientPillButton` and `GradientProgressBar`
- [x] T017 [US2] `test/design_system_test.dart`: for light and dark — sizes (44 icon button, 64 nav, 76×48 pill, 24/32 radii), gradient/glass colours from tokens, semantics labels and selected flag, disabled state, long-label no overflow at 320 width
- [x] T018 [US2] `test/goldens/design_system_golden_test.dart`: gallery light and dark, Windows only (research R5); generate the PNGs

## Phase 5: User Story 3 — glass fallback (P2)

- [x] T019 [US3] Tests in `test/design_system_test.dart`: with `GlassScope(blur: false)` no `BackdropFilter` and the solid colour is used; with `blur: true` the nav bar, card and sheet use `BackdropFilter`

## Phase 6: User Story 4 — motion off (P2)

- [x] T020 [US4] Tests in `test/design_system_test.dart`: with `disableAnimations` the skeleton has no running ticker, the sheet and tab pill reach the end state in one frame, `FadeScaleIn` shows at full opacity at once

## Phase 7: Polish

- [x] T021 [P] Update `docs/architecture/design-system.md` (palette, Nunito, glass + fallback flag, motion rules, shared pieces; gradient/glass rule supersedes "no decorative gradients")
- [x] T022 Run quickstart steps 2–5 and record real output; `graphify` not present in this checkout (skip `graphify update`). 2026-11-29: format 0 changed, analyze no issues, 931 tests passed, 4 goldens passed, `flutter build web` OK. Steps 7–8 (emulator) not run in this session.

## Dependencies

Setup → Foundational → US1 → US2 → (US3, US4 in parallel; both extend the US2 test file) → Polish.

## Parallel examples

- T009, T010, T015 touch different new files and can be written together.
- T021 can run alongside T019/T020.

## Implementation strategy

MVP = Phases 1–3 (the app in the new palette and font, all tests green), committed on its own;
then shared pieces (Phase 4) in a second commit; fallback/motion tests and docs last.
