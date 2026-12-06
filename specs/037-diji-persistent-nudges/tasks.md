---
description: "Task list for 037 Dizzy persistent nudges"
---

# Tasks: Dizzy persistent nudges

**Input**: `specs/037-diji-persistent-nudges/` (spec, research, plan, copy-bank)  **Tests**: required.
**Gate**: do not start T010 and after until the lead approves the copy bank (stop 2).

## Phase 0: Decisions and docs (done)

- [x] T001 Spec, research, ADR-0021, ADR-0022, constitution proposal (commit e4385e2)
- [x] T002 Lead approval 2026-12-06, ADR status Accepted, constitution 3.1.0 applied, mascot renamed Dizzy in docs
- [x] T003 Four design boards committed; plan.md, tasks.md, copy-bank.md written (stop 2)

## Phase 1: Foundational (after stop 2)

- [x] T010 `lib/l10n/diji_copy.dart` from copy-bank.md: all texts, slot filling, rotation without immediate repeat, public lock-screen texts; `test/diji_copy_test.dart` (FR-002, FR-003): at least 6 per situation and tone, title <= 40, body <= 110 with longest slot values, slots allowed, forbidden words, rotation never repeats
- [x] T011 [P] `DijiSettings` new fields with defaults (tone `persistent`, `dailyStart` false, `sendTime`, `lessUntil`, `sleptOn`, `toneBackNotice`, swipe counters); unknown tone value maps to Nhẹ nhàng; repository; `test/diji_settings_test.dart` (FR-005, SC-001); not on the ADR-0013 sync list
- [x] T012 [P] `lib/services/diji_config.dart` constants: ladder +2/+5/+8/+12/+20, caps 5/8, swipe limits 2 and 3, follow-up 60 min, goal window 14 days, horizon 3 days, ids 7001-7005 and 7101-7199, channel ids (FR-001)
- [x] T013 [P] Local reaction records (`diji_reaction.dart`, repository), cleared by delete-all and sign-out, excluded from sync and export; test (FR-007, SC-004)

## Phase 2: US A1 Ladder (P1)

- [x] T020 [US-A1] `DijiRules.ladder` and cap, quiet-hours, break, mute, sleep, late-night rules; one test per rule in `test/diji_ladder_test.dart` (FR-001); streak 0 picks L2z
- [x] T021 [US-A1] Native `screenState` method and screen-off receiver (Kotlin), `native_bridge.dart` wrapper (no-op on web), docs in `docs/architecture/native-bridge.md`; native checklist on the emulator (constitution V)
- [x] T022 [US-A1] `local_notifications.dart`: channels `diji_persistent` and `diji_daily` (high importance, private visibility), action buttons per step, payload routes, `getActiveNotifications` wrapper
- [x] T023 [US-A1] `diji_notifier.dart`: plan 7001-7005 on leave, cancel on return or return button or screen-off, step 3 stores the recommender's one clip, step 5 sets `sleptOn`; wire `diji_providers.dart` and `app.dart`; `test/diji_ladder_flow_test.dart` (acceptance 1-5, 7, 8)
- [x] T024 [US-A1] Swipe detection at app open; two in a row set tone back from next day and queue "tone-back"; tests (acceptance 6)

## Phase 3: US B1 Daily start (P1)

- [x] T030 [US-B1] `lib/services/diji_daily_plan.dart` pure planning; tests: two a day maximum, morning and follow-up, evening replaces follow-up and spec 033 reminder, within 14 days, quiet hours, all ticked, break, mute, after sleep step, three-day horizon and stop after absence, re-plan on tick, unknown send time plans nothing (`test/diji_daily_plan_test.dart`)
- [x] T031 [US-B1] Notifier integration: plan at app open and on task or setting change; ids 7101-7199; cancel only own ranges; swipe three in a row gives one a day for 7 days; tests
- [x] T032 [US-B1] Routes: "Coi việc hôm nay", "Mở kế hoạch", "Nhận động lực" (one clip without a session, then Hôm nay), "Mở Focus"; a button tapped after the process was killed opens the right screen and invents no session; widget tests (ADR-0022)
- [x] T033 [US-B1] Hôm nay one-time messages ("ask-time", "tone-back", "less-daily"); skipping keeps part B off; tests

## Phase 4: US AB1 Settings and preview (P2)

- [x] T040 [US-AB1] Cài đặt > Dizzy: third tone, notes, "Nhắc bắt đầu mỗi ngày", send time, permission explanation, strings in `app_strings.dart` (Vietnamese); everyone defaults to Nhẹ nhàng and part B off
- [x] T041 [US-AB1] Xem thử screen: sample after 5 seconds per tone and for part B; Kiên trì shows the five steps 5 seconds apart; Android-only parts hidden elsewhere
- [x] T042 [US-AB1] Widget tests of both screens and the permission-denied path (acceptance AB1 1-3)

## Phase 5: Verification

- [x] T050 Light and dark goldens for Cài đặt Dizzy and Xem thử, regenerated and viewed (SC-002)
- [ ] T051 README (demo script, mapping), `docs/architecture/data-model.md`, `design-system.md`, new `docs/architecture/dizzy-notifications.md` (freezing limit, approximate swipe detection, battery savers, iOS 64-notification and background-only limits)
- [ ] T052 Gate: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`; record real output
- [x] T053 (partly run, see report: "Mở kế hoạch" and the latest build not run on the emulator) Emulator check with app data backed up first: preview each tone, notifications show, each button opens the right screen, returning cancels the rest, then restore data and make sure demo mode is off (SC-003)
- [ ] T054 Final report to the lead: commands passed or failed, parts not checked (real phone, Xiaomi/Oppo battery savers, long screen lock, Play policy for exact alarms not used), and what the lead must do
