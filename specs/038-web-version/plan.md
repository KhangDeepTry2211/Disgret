# Implementation Plan: DisGret web version (v1)

**Branch**: `feature/038-web-version` | **Spec**: [spec.md](spec.md) | **Research**:
[research.md](research.md) | **Data**: [data-model.md](data-model.md) | **Contracts**:
[contracts/firestore.md](contracts/firestore.md) | **Constitution**: [constitution-proposal.md](constitution-proposal.md)

## Summary

A second app entry for the browser. `main.dart` runs `DisGretWebApp` when `kIsWeb`. It reuses the
data layer, repositories, providers, Firebase services and pure rules, and adds its own theme,
router, shell, screens and widgets under `lib/web/`. Social features reuse the spec 034 collections
(`photos`, `friendships`, `shareProfiles`, `blocks`, `reports`) and add groups, achievements,
claims and proof. No Cloud Functions, no Cloud Storage, no TTL, no deploy.

Scenarios served (constitution I): **S2** (Dizzy on return, the core), **S1** (Today, Plan, Focus
start), **S3** (Sổ theo dõi, streaks, friends, groups). Criteria moved: R-codes of specs 016, 032
and 034 for the shared parts; the new web criteria are SC-001 to SC-008 of the spec.

## Technical Context

- Flutter 3.47 web, Dart ^3.13.7, Riverpod 3, go_router 18, Hive (IndexedDB on web), Firebase Auth
  and Firestore on the Spark plan. New assets only: fonts. New packages: none planned (`package:web`
  is transitive; if it must be declared, that is a one-line `pubspec.yaml` change and an ADR note).
- Target: modern desktop Chrome and Edge first; Firefox and Safari are not tested in v1.
- Performance goals: first load of the preview build under 5 s on a normal home connection (to
  measure), no `BackdropFilter` on large areas, one font file per weight actually used.
- Testing: unit tests for every pure rule, widget tests per screen, goldens (light and dark) for the
  shell and each phase's screens, rules tests on the Firestore emulator (port 8089).
- Constraints: Spark quota (R5), images in Firestore (200 KB moments, 300 KB proof), no listeners on
  the feed, local-first, no analytics.

## Constitution Check (version 3.1.0)

| Principle | Status | Note |
|---|---|---|
| I scenarios | Pass | Every screen names S1, S2 or S3 in `ui-diff.md` and tasks |
| I one competing study entry | Pass | Today's "Bắt đầu Focus" is the entry; the overlay returns to the same session |
| I bounded reels | Pass | One clip then back (FR-024) |
| I only social feature = private photo sharing | **Needs amendment** | Groups and achievements are a new social mechanic; member counts and "n người đã săn được" are counts |
| I reporting and blocking wherever others' content appears | Pass once built | FR-045; group claims and award cards included |
| II only photos sent to friends leave the device | **Needs amendment** | The redacted grade-sheet photo goes to group admins |
| II data minimisation and allow-lists | **Needs ADR update** | New fields (group, claim, grades, titles) need ADR-0019 additions |
| II fonts and videos bundled | Pass for fonts; videos follow ADR-0020 | Clips are streamed from the static host, none bundled |
| III backward compatibility | Pass | New fields have defaults; no box reused |
| IV layered simplicity | Pass | Pure rules in `lib/data` or `lib/services`; widgets never touch Hive or Firestore |
| V verification | Pass by gates | format, analyze, test per phase; rules tests in phase 7 |
| Platform: Android only, web for UI iteration | **Needs amendment** | Web becomes a supported platform in v1 |

The lead approved the spec on 2026-12-06 but has not approved the amendments. Phases 1 to 4 are
code on a feature branch that ships nothing and sends nothing; **nothing in phases 5 to 7 is
started before the amendments and ADRs are approved**.

## Structure

```text
lib/
  main.dart                      # one branch: kIsWeb -> DisGretWebApp
  theme/web_theme.dart           # WebColors tokens, WebPalette extension, ThemeData light/dark
  web/
    web_app.dart                 # MaterialApp.router, theme mode, locale, reduced motion
    web_config.dart              # breakpoints, content width, motion durations, thresholds (later)
    data/web_theme_repository.dart   # theme mode in Hive (new profile key, default = follow OS)
    router/web_router.dart       # 5 tabs + /shop + /settings
    shell/                       # web_shell, web_rail, web_pill_nav, web_bottom_bar, theme_toggle
    widgets/                     # web_button, web_sheet, web_skeleton, web_focus_ring
    dizzy/                       # dizzy_expression, dizzy_art (SVG layers), dizzy_view
    screens/                     # one folder per tab; phase 1 has placeholders only
assets/fonts/                    # BricolageGrotesque, BeVietnamPro (+ OFL texts)
test/web/                        # widget, golden and unit tests
specs/038-web-version/           # this folder
```

Dependents checked before editing shared files: `main.dart` (only entry), `pubspec.yaml` (fonts),
`lib/data/hive_boxes.dart` (no change: the theme key lives in the existing profile box and is not
synced, to be confirmed against `SyncScope` in task 038-T010).

## Phases (each ends with format, analyze, test, a run in Chrome and a short report)

| Phase | Content | Tasks |
|---|---|---|
| 1 Foundations | Web builds and runs; router with 5 tabs; tokens, fonts, rail, pill nav, buttons, sheets, skeleton, theme toggle; `DizzyView`; shell goldens | 038-T010 to T029 |
| 2 Core screens | Today, Focus (real timer), Plan, Stats, Notebook, Shop on existing Hive data | T030 to T049 |
| 3 Dizzy return | Away timer, levels, overlay, title and icon, optional notification, settings, local log, reels entry, CORS check | T050 to T069 |
| 4 Auth and sync | Web sign-in, profile document, offline-safe | T070 to T079 |
| 5 Friends | Requests, capture, resize, feed (20, cache), viewer, three reactions, consent, report, block | T080 to T109 |
| 6 Groups | Create, join, admin, achievements, claim, redact, queue, review, titles, award card | T110 to T149 |
| 7 Hardening | Rules tests, states, accessibility, performance, `flutter build web`, then stop and ask the lead | T150 to T169 |

## Risks

- A Flutter web build is large; the first load may miss 5 s. Mitigation: measure in phase 1, no
  large `BackdropFilter`, deferred loading of the group and friends code if needed.
- `dart:io` code paths run only when reached; the web entry must never reach them (checked by a
  test that builds the web entry in the test environment and by `flutter build web`).
- Spark read quota (R5). Mitigation in the data layer, measured in phase 5.
- The grade-sheet photo is sensitive. Mitigation: redaction before upload, admin-only rules, delete
  on decision, withdraw, no logging, the amendment and ADR first.

## Differences between the boards and the decisions

| Board says | Decision used |
|---|---|
| Feed message box "Nhắn cho Minh…" | Removed; three private reactions only |
| "3/4 buổi tuần này" on Plan | Removed |
| Focus panel timeline 2/5/8/12/20 min | Rewritten to what the web can do (FR-026) |
| Angry thresholds under 1 / 1 to 5 / over 5 | Same, plus 20 s grace, one config |
| "Tập trung thật 78%" and "Rời Focus 1,4 lần/giờ" | Definitions of FR-011a, "Chưa đủ dữ liệu" below 3 sessions |
| Counts "128 thành viên · 107 người đã có danh hiệu", "12 người đã săn được" | Shown only if the constitution amendment allows group counts; otherwise removed (open point in the proposal) |
| No consent, report or block screens | Designed in the same style from ADR-0019 and shown to the lead |
