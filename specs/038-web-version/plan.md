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
  and Firestore on the Spark plan. New assets only: fonts. New packages: `package:web`
  (already transitive) declared directly in phase 3, noted in ADR-0024.
- Target: modern desktop Chrome and Edge first; Firefox and Safari are not tested in v1.
- Performance goals: first load of the preview build under 5 s on a normal home connection (to
  measure), no `BackdropFilter` on large areas, one font file per weight actually used.
- Testing: unit tests for every pure rule, widget tests per screen, goldens (light and dark) for the
  shell and each phase's screens, rules tests on the Firestore emulator (port 8089).
- Constraints: Spark quota (R5), images in Firestore (200 KB moments, 300 KB proof), no listeners on
  the feed, local-first, no analytics.

## Constitution Check (version 3.2.0, applied 2026-12-07)

| Principle | Status | Note |
|---|---|---|
| I scenarios | Pass | Every screen names S1, S2 or S3 in `ui-diff.md` and tasks |
| I one competing study entry | Pass | Today's "Bắt đầu Focus" is the entry; the overlay returns to the same session |
| I bounded reels | Pass | One clip then back (FR-024) |
| I social features | Pass by design | Friend photos (ADR-0019) and groups (ADR-0025), within the listed limits; a group shows its member count only (FR-064) |
| I reporting and blocking wherever others' content appears | Pass once built | FR-045; group claims and award cards included |
| II photos and data leaving the device | Pass by design | The two kinds of photo; allow-lists of ADR-0019 and ADR-0025 |
| II fonts and videos | Pass | Fonts bundled; web streams clips (ADR-0020) |
| III backward compatibility | Pass | New fields have defaults; no box reused |
| IV layered simplicity | Pass | Pure rules in `lib/data` or `lib/services`; widgets never touch Hive or Firestore |
| V verification | Pass by gates | format, analyze, test per phase; rules tests with the emulator |
| Platform | Pass | The web is a supported target (ADR-0026) |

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
| "Tập trung thật 78%" and "Rời Focus 1,4 lần/giờ" | Definitions of FR-015, "Chưa đủ dữ liệu" below 3 sessions |
| Counts "128 thành viên · 107 người đã có danh hiệu", "12 người đã săn được" | Member count only; the other two are removed (lead, 2026-12-07, FR-064) |
| No consent, report or block screens | Designed in the same style from ADR-0019 and shown to the lead |

## Phase 8: first run on the web

- `lib/providers/onboarding_actions.dart`: the save step moved out of the phone's screen.
- `lib/web/data/web_onboarding.dart`: step order and the unfinished answers (profile box keys
  `web_onboarding_draft`, `web_onboarding_skipped`, `web_onboarding_card_hidden`; not synced).
- Reminder card: `webSetupCardProvider` in `lib/web/web_providers.dart`, drawn by Trang chủ.
- `lib/web/screens/web_onboarding_screen.dart` at `/welcome`, outside the shell.
- No new synced field, so ADR-0013 does not change.

## Phase 8, part C: Sổ theo dõi

- `lib/providers/focus_session_provider.dart` (shared with the phone): the finished session keeps
  `saved`, `rating` and `note`; `save()` merges with what is already stored.
- `lib/web/data/web_notebook.dart`: cell states, the tick window and the first month, on the phone's
  `HabitHistory` rules (leave days, schedules, completion by Focus minutes).
- `lib/web/screens/web_notebook_view.dart` and `lib/web/widgets/web_line_chart.dart`: grid, months,
  charts.
- Route `/stats/notebook`; the open section is remembered in memory (`webStatsMemoryProvider`).
- `lib/data/repositories/profile_repository.dart`: key `daily_minutes_goal`, written by the shared
  `saveOnboarding` and by Cài đặt through `dailyMinutesProvider`; on the sync allow-list (ADR-0013,
  lead's approval 2026-12-08). Rules unchanged. The phone's chart draws it too.
- `lib/web/widgets/web_enter_confirms.dart`: Enter presses the OK button of the time picker.
- Narrow grid: the name column is drawn apart from a horizontally scrolling day area
  (`_ScrollingDays`).
