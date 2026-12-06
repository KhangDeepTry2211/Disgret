# Dizzy notifications: how they work and where they are weak

Spec 037, ADR-0021 (Kiên trì ladder), ADR-0022 (daily start nudges). Dizzy is the mascot's display
name; identifiers and storage keys still say "diji" until a later rename.

## What is planned and where

| Part | Ids | Channel | Planned when |
|---|---|---|---|
| Ladder (Kiên trì) | 7001-7005 | `diji_persistent` | the student leaves a running Focus session |
| Start nudges (part B) | 7101-7199 | `diji_daily` | every app open, and when a task, goal or setting changes: today and the next two days |
| Spec 032 nudges (Nhẹ nhàng, Thẳng thắn) | 7001-7003 | `diji` | the student leaves a running Focus session |
| Plan reminders (spec 033) | 8000-8099 | `diji_plan` | as before; an evening start nudge replaces that day's reminder |

Everything is a local notification (`flutter_local_notifications` 22.0.0) with an **inexact** alarm
(no `SCHEDULE_EXACT_ALARM`, no `USE_EXACT_ALARM`): Android may deliver it a few minutes late, and the
text never states a time. While the app process lives a Dart timer also shows each ladder step on
time; the alarm is the fallback. Caps (5 per session, 8 per day for the ladder, 2 per day for part
B) are constants in `lib/services/diji_config.dart`.

## Known limits

0. **Inexact alarms can be late (seen on the emulator, 2026-12-06).** Dizzy uses
   `inexactAllowWhileIdle`, so `dumpsys alarm` showed windows from a few minutes up to `+1h`. A
   start nudge or a Kiên trì step can arrive that much late. The ladder steps are a few minutes
   apart, so on a real phone in Doze they may bunch together. Exact alarms are not used (Play
   policy).
   After a killed process the old ladder alarms stay in Android; the next app open cancels them
   (`reconcile`), but until then they may fire.
1. **A frozen process cannot cancel.** When Android freezes or kills the app process (the Reset
   break foreground service is not running), a notification that is already scheduled still fires
   even if the student then locks the screen or comes back from another route. Coming back to the
   app cancels the rest as soon as the app runs again. The screen-off receiver belongs to
   `MainActivity`, so it only works while the activity exists.
2. **Swipe detection is approximate.** Dizzy compares the notifications it delivered with
   `getActiveNotifications()` at the next app open. A notification that left the shade without a
   tap counts as swiped away. A tap that the app has not processed yet, a "clear all", or a system
   that removes notifications can look the same. Taps and buttons are marked as answers first and
   are not counted.
3. **Lock screen.** The channels use `visibility: private`, so Android shows its own "content
   hidden" line on a locked screen. `flutter_local_notifications` 22.0.0 has no `publicVersion`, so
   the generic lines in the copy bank (`DijiCopy.lockedPersistent`, `lockedDaily`) cannot be shown
   without native code. **Decision of the project lead (2026-12-06): keep the system's default line;
   no native code for this.** Nothing on a locked screen names a task, a subject or a reason.
4. **Battery savers.** Phones from Xiaomi, Oppo, Vivo and others may delay or drop scheduled
   notifications. Not tested on a real phone.
5. **Exact alarms** are not used. Google Play's policy for them was not verified in this work.
6. **Three absent days.** Only three days are planned at each open, so after three days without
   opening the app nothing is left to fire.
7. **iOS and web** are unsupported: iOS keeps at most 64 pending local notifications and only knows
   that the app went to the background (no screen-lock signal); the Android-only parts are hidden.

## Measurements

For every notification Dizzy keeps, on the phone only, when it was due, whether it was delivered,
swiped or answered (back to study within 10 minutes for the ladder; a task ticked or a session started
within 60 minutes for part B) and whether the student turned Dizzy off afterwards. They are in the
profile box under `diji_reactions` (at most 200), are not synced or exported, and are removed by
"Xoá toàn bộ dữ liệu" and by sign-out (constitution 3.1.0, Principle II).
