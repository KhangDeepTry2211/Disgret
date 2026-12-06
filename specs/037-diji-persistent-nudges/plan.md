# Implementation Plan: Dizzy persistent nudges

**Branch**: `feature/037-diji-persistent-nudges` | **Spec**: [spec.md](spec.md) | **Research**:
[research.md](research.md) | **Copy**: [copy-bank.md](copy-bank.md)
**Decisions**: ADR-0021 (Kiên trì ladder), ADR-0022 (daily start nudges), constitution 3.1.0.

**Naming**: the mascot's display name is Dizzy. Code identifiers, file names, channel ids and storage
keys keep "diji" (`DijiView`, `DijiSettings`, `DijiConfig`, `diji_copy.dart`, `diji_persistent`,
`diji_daily`); a separate chore branch renames them later. All new UI text uses "Dizzy".

## Summary

Two optional, off-by-default features on top of spec 032's notification layer:

- **A, tone Kiên trì**: after the student leaves a running Focus session, five notifications at
  +2, +5, +8, +12, +20 minutes. Caps 5 per session and 8 per day. Returning cancels them all. A
  locked or switched-off screen is not a distraction (one new native method, no permission).
- **B, daily start nudges**: at most two a day outside a session, planned for the next three days at
  every app open, text chosen from today's task counts and the semester goal, silent when nothing is
  needed, stops after three absent days.

No new package, no network, no new permission, no exact alarm. Everything is local.

## Technical Context

- Flutter 3.47, Dart ^3.13.7, Riverpod 3, Hive, `flutter_local_notifications` 22.0.0 with `timezone`
  (already used), inexact alarms. Kotlin layer over MethodChannel `focus/native`.
- Existing pieces reused: `DijiSettings`, `DijiConfig`, `DijiRules` (pure), `DijiNotice`,
  `DijiAction`, `DijiNotifications`/`LocalDijiNotifications`, `LocalNotifications.shared`,
  `PlanReminders`, `DijiView`, the one-clip route of spec 032, `NativeBridge`.
- Id ranges: study reminders < 1000; ladder 7001-7005; part B 7101-7199; plan reminders 8000-8099.
  `cancelAll` of each feature cancels only its own range.
- Channels (importance cannot be raised later, so new ids): `diji_persistent`, `diji_daily`, both
  high importance, lock-screen visibility private (generic public text, see copy-bank.md).
- Target: Android. iOS and web: Android-only parts hidden; iOS limits documented (64 pending
  notifications, only "went to background" is known, no screen-lock signal).
- Testing: unit tests for every pure rule, widget tests for the settings and preview flows,
  goldens (light and dark) for Cài đặt Dizzy and Xem thử, emulator check for notifications.

## Differences between the design boards and the approved decisions

The boards in `design/redesign-2026-11/screens/Dizzy-*.png` are drafts. Where they disagree with a
decision of the lead, the decision wins:

| Board says | Approved decision used |
|---|---|
| Card "Học sinh dưới 18 tuổi" implies an age | No age is asked or stored; everyone starts on Nhẹ nhàng until they choose |
| Channel `diji_nudge` | `diji_persistent` and `diji_daily` (two channels, ADR-0021/0022) |
| `SCHEDULE_EXACT_ALARM` "người dùng cấp" | No exact alarm; inexact only, a few minutes late is accepted |
| Lock screen shows "Chuỗi 27 ngày" and "hợp lý do Gia đình" | Visibility private: generic text when locked; the reason's name is never in text |
| Morning text "Mẹ vẫn đang chờ tin vui" | The reason's name is not used; texts name no task, subject or person |
| "Vắng 3 ngày thì Dizzy ngủ" | Kept: next three days only are planned |
| "Chỉ khi bạn bật … nút Xem thử" | Kept; preview sends after 5 seconds |
| iOS "dùng category" | Android action buttons; iOS is unsupported |
| Board 3 "Nhận động lực" on every part B notification | Kept; opens exactly one clip without a session |
| Weekly study-week ("tuần thi") shorter texts | Not built: no exam data exists; out of scope |

## Constitution Check (3.1.0)

| Principle | Result |
|---|---|
| I Scenario scope | A serves S2 (R2.1); B serves S1 and S3 (R2.2). One clip max per action, no feed, no second entry into a session, caps are named constants, mute and quiet hours win, stops after three absent days, no streak-loss threat, no comparison, no restarting snooze (new Principle I bullet) |
| II Privacy | Nothing leaves the phone; no new permission (`POST_NOTIFICATIONS` exists); reaction measurements local, never synced or exported, cleared with local data (new Principle II sentence); no age stored; no names in notification text |
| III Data | New keys have defaults; unknown values map to defaults; not on the ADR-0013 sync list; old data readable |
| IV Layering | Rules are pure functions in `lib/services/`; widgets use providers; notifications stay behind `DijiNotifications`; one new `focus/native` method documented in `native-bridge.md`; no new package |
| V Verified | format, analyze, test, goldens, emulator check with data backup; real-phone items listed as untested |
| VI Traceability | spec, research, plan, tasks, copy-bank, ADR-0021, ADR-0022, README, docs |
| VII Collaboration | AGENTS.md and CLAUDE.md followed; stop 2 awaits the lead before UI or code |

No violation, no complexity exception needed.

## Design of the parts

**Ladder (A)**: `DijiRules.ladder(...)` returns the list of (step, time) to plan from: leave time,
settings, today's count, quiet hours, break, mute, sleep-flag, screen state. `DijiNotifier` plans the
five ids 7001-7005 on leave, cancels them on return, on a return button, on screen-off while alive,
and when a cap is hit. Step 3 asks the recommender for one clip at planning time and stores only its
id in the payload. Step 5 sets a `sleepingOn` day flag that silences A and B for that day.

**Swipe detection**: at app open compare notifications Dizzy marked delivered with
`getActiveNotifications()`; one that was delivered and is neither active nor answered counts as
swiped. Approximate; documented. Two in a row (ladder) set the tone back to Nhẹ nhàng from the next
day and queue the "tone-back" message; three in a row (part B) set one-a-day for 7 days.

**Screen state**: native method `screenState` returns `{interactive, locked}` using
`PowerManager.isInteractive` and `KeyguardManager.isKeyguardLocked` (as `StudyChecks` does). A
screen-off broadcast receiver registered while the app process lives lets Dart cancel the plan.
Limit: when Android freezes the process, an already planned notification cannot be cancelled; this
is written in `docs/architecture/native-bridge.md` and in the README.

**Daily plan (B)**: `DijiDailyPlan.plan(now, settings, tasksByDay, goals, mutedOn, sleptOn,
lastOpen)` is pure and returns at most two notifications per day for the next three days (7101-7199):
morning at the send time, then a follow-up +60 min if nothing is ticked, or an evening nudge when a
semester goal is within 14 days (it also replaces that day's plan reminder of spec 033). Quiet hours
22:00-07:00, all-ticked, break and mute give nothing. Re-planned at app open and when a task is
ticked, added, removed or a setting changes. The text and situation (BM, BMd, BN, BF, BE) are chosen
at planning time from `DijiCopy`.

**Copy**: `lib/l10n/diji_copy.dart` is the only place with sentences (copy-bank.md once approved):
rotation without repeating, slot filling, public lock-screen texts, tests for length, slots and
forbidden words.

**Measurements**: a small local record per nudge (step or situation, planned day, answered, returned
within 10 minutes or ticked/started within 60 minutes, turned Dizzy off). Stored in the profile box,
cleared by "Xoá toàn bộ dữ liệu" and sign-out, never synced or exported.

## Structure

| File | Role |
|---|---|
| `lib/services/diji_config.dart` | add constants: ladder minutes, caps (5/8), swipe limits (2 and 3), follow-up 60 min, goal window 14 days, horizon 3 days, id ranges, channel ids |
| `lib/services/diji_rules.dart` | ladder planning, caps, silence rules, swipe rules (pure) |
| `lib/services/diji_daily_plan.dart` (new) | part B planning (pure) |
| `lib/l10n/diji_copy.dart` (new) | copy bank, rotation, slots |
| `lib/data/models/diji_settings.dart` | new fields with defaults: tone value persistent, `dailyStart`, `sendTime`, swipe counters, `lessUntil`, `sleptOn`, `toneBackNotice` |
| `lib/data/models/diji_reaction.dart` (new) + repository | local measurements |
| `lib/services/local_notifications.dart` | two channels, action buttons, private visibility, `getActiveNotifications`, payload routes |
| `lib/services/diji_notifier.dart` | plan, cancel, preview, delivered log |
| `lib/services/native_bridge.dart` + Kotlin | `screenState` method and screen-off receiver |
| `lib/providers/diji_providers.dart`, `lib/app.dart` | wire leave, return, app open, task changes |
| `lib/screens/diji_settings_screen.dart` | third tone, daily switch, send time, Xem thử |
| `lib/screens/` Xem thử screen (new, name in T020) | preview of each tone and part B |
| Hôm nay screen + `lib/widgets/diji/` | one-time messages, ask-time question |
| `lib/router/app_router.dart` | notification routes: today's list, plan, one clip without session, Focus |
| `lib/l10n/app_strings.dart` | settings and preview UI strings |
| `docs/architecture/native-bridge.md`, `data-model.md`, `design-system.md`, `README.md` | document |
| `docs/architecture/dizzy-notifications.md` (new) | limits: freezing, swipe detection, battery savers, iOS |
| `test/` | unit, widget, goldens |
