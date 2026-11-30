# Implementation Plan: Term goals and milestones

**Branch**: `feature/033-semester-goals` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

## Summary

Pure rules and two new record types, rewards added to the computed pearl balance, five screens
reached from Tiến độ, and Diji reminders before dates.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter 3.47

**Primary Dependencies**: existing ones plus `image_picker` (flutter.dev, maintained, Android
photo picker, web support; no permission added). Alternatives: `file_picker` (more permissions,
third party), a hand-written MethodChannel (more Kotlin to maintain).

**Storage**: Hive boxes `terms`, `milestones`, `milestone_photos`

**Testing**: unit, widget, Windows goldens, emulator

**Constraints**: offline; no account; no new Android permission

## Constitution Check

| Principle | Result |
|---|---|
| I Scenario scope | S3; one primary action per screen; no social feature, no comparison |
| II Privacy | self-entered scores; no name or number; photos stay on the phone; removed on sign-out |
| III Data | new boxes, defaults, unknown enum values map to defaults; rules pure and tested |
| IV Layering | screens use providers; one new dependency justified above |
| V Verified | format, analyze, test, goldens, emulator |
| VI Traceability | spec, plan, tasks, analyze; ADR-0018; README |

## Structure

| File | Role |
|---|---|
| `lib/data/models/term.dart`, `milestone.dart` | records |
| `lib/data/repositories/term_repository.dart`, `milestone_repository.dart` | storage |
| `lib/services/term_rules.dart` | suggestion, needed score, plan completion, checks, insight |
| `lib/data/goal_rewards.dart` | rewards and caps (next to `pearls.dart`) |
| `lib/services/plan_reminders.dart` | dates to reminders |
| `lib/providers/term_providers.dart` | notifiers; reward total into `pearlsEarnedProvider` |
| `lib/screens/terms/`, `lib/screens/milestones/` | screens |

Dependents to check: `pearlsEarnedProvider` (corner, Hôm nay badge), `HiveBoxes.all` (clear,
sign-out), Diji settings, `LocalNotifications`, `ProgressScreen`.
