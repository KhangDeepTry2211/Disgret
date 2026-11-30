# Implementation Plan: Diji nudges

**Branch**: `feature/032-diji-nudges` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

## Summary

Pure ladder rules with one config file; a `DijiController` fed by the focus session's leave and
return; notifications through the already bundled plugin; a return sheet, a clip screen, a return
screen and a settings screen.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter 3.47

**Primary Dependencies**: Riverpod 3, go_router, material_ui, flutter_svg,
flutter_local_notifications 22.0.0 (no new dependency)

**Storage**: Hive profile box, key `diji_settings`

**Testing**: flutter_test (unit, widget, Windows goldens); emulator check

**Constraints**: offline; no new Android permission; web and iOS show no Android-only parts

## Constitution Check

| Principle | Result |
|---|---|
| I Scenario scope | S2; one clip, no feed or social; one primary action per screen; no second entry into a session (nudges only return to the running one) |
| II Privacy | nothing leaves the phone; no new permission; truthful privacy text (ADR-0017) |
| III Data | new key with defaults, unknown values map to defaults; pure rules tested |
| IV Layering | widgets use providers; notifications behind a service; no new MethodChannel method |
| V Verified | format, analyze, test, goldens, emulator; no Kotlin change |
| VI Traceability | spec, plan, tasks, analyze, ADR-0017, README |

## Structure

| File | Role |
|---|---|
| `lib/services/diji_config.dart` | every constant of the rules |
| `lib/services/diji_rules.dart` | ladder, quiet hours, late night, mute, takeover |
| `lib/data/models/diji_settings.dart`, `lib/data/repositories/diji_settings_repository.dart` | settings |
| `lib/services/local_notifications.dart` | the one plugin: init, taps by payload |
| `lib/services/diji_notifier.dart` | show, schedule, cancel Diji notifications; no-op off Android |
| `lib/providers/diji_providers.dart` | settings notifier, `DijiController`, milestone |
| `lib/widgets/diji/` | `DijiView`, return sheet |
| `lib/screens/diji_pick_screen.dart`, `diji_back_screen.dart`, `diji_settings_screen.dart` | screens |
| `lib/app.dart`, `lib/router/app_router.dart` | wiring and routes |
| `lib/services/reel_recommender.dart`, `lib/screens/motivation_screen.dart` | clip without pins; a chosen reel; return screen after it |
| `lib/services/reminder_service.dart` | uses the shared plugin; cancels only reminder ids |

Dependents to check: `ReminderService` (app.dart, reminder providers and tests), the router,
`MotivationScreen` (spec 002/028 tests), `focus_feedback.dart` (unchanged).

## Phase artifacts

[research.md](research.md), [data-model.md](data-model.md), [contracts/diji.md](contracts/diji.md),
[quickstart.md](quickstart.md).
