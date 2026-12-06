# Research: Dizzy persistent nudges

Read on 2026-12-06: CLAUDE.md, AGENTS.md, constitution 3.0.0, ADR-0003, 0014, 0015, 0017, 0018,
spec 032, spec 033 (via the code), spec 036 (branch `feature/036-diji-onboarding-reels`, not merged),
`diji_settings.dart`, `diji_config.dart`, `diji_rules.dart`, `diji_notifier.dart`,
`local_notifications.dart`, `plan_reminders.dart`, the Android manifest, `FocusGuardService.kt`,
`StudyChecks.kt`, `native_bridge.dart`, and the boards `DijiNotif` and `DijiSettings` in
`design/redesign-2026-11/screens/`.

## R1. What the repository already has

- Dizzy today: `DijiSettings` (enabled default **true**, threshold 2/5/10, tone gentle/direct,
  clip suggestions, quiet hours, mute day, plan reminders), a ladder of at most 3 notifications
  (`DijiRules.plan`), ids 7001–7003, channel `diji`, inexact alarms
  (`AndroidScheduleMode.inexactAllowWhileIdle`) as the fallback and an in-app timer while the
  process lives. Plan reminders (spec 033) use ids 8000–8099, one a day at 18:00 or the nearest
  daytime hour.
- Permissions in the manifest: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, usage access and
  overlay (Reset break). No `SCHEDULE_EXACT_ALARM`, no `USE_EXACT_ALARM`.
- Plugin: `flutter_local_notifications` 22.0.0 and `timezone`; no new package is needed.

## R2. Differences between the brief and the repository

| Brief | Repository today | What this spec does |
|---|---|---|
| "Học sinh/Sinh viên choice already in onboarding" | `StudyLevel { highSchool, university }` exists in the **semester term setup** (spec 033), not in onboarding, and only when the student makes a term | The Persistent tone is never a default; nothing reads or stores an age. Spec 036 plans a "learner type" question; it can set the same key later |
| "Study window from onboarding" | No such answer exists. `StudyTime` (morning…night) is only computed from past sessions, for the final-term remark. Spec 036 plans "best study time" but is not merged | Dizzy asks once on Hôm nay and stores `sendMinute` itself; spec 036 may fill the same key |
| "Ngày người dùng chọn nghỉ" | No rest-day concept. There is "Hôm nay đừng nhắc nữa" (`mutedOn`) | Only the mute day is used (question Q4) |
| Default off | `DijiSettings.enabled` defaults to **true** (spec 032, approved) | Old behaviour stays; the NEW tone and part B default to off |
| ADR numbers 0021 and 0022 | Spec 036 research proposes an "ADR-0021" for onboarding at its stop 2 (not written yet) | 037 takes 0021 and 0022 as asked; spec 036 must use 0023 (question Q1) |
| Design canvas | Not in the repository; read only the boards in `design/redesign-2026-11/screens` | Behaviour from the brief; art for the owl faces still needed (Q2) |
| "Dizzy đổi nét mặt" (normal / alert / asleep) | `DijiView` has four states (see `mascots/meta.json`) | Map the three faces to existing states first; new art only if the boards differ |

## R3. Screen lock is not a distraction (native)

- Today the leave is detected by the Flutter lifecycle (`paused`). Locking the phone also pauses
  the app, so it would start a ladder.
- Native already has `PowerManager.isInteractive` and `KeyguardManager.isKeyguardLocked` (in
  `FocusGuardService.kt` and `StudyChecks.kt`). Plan: add one method on `focus/native`,
  `screenState` (interactive, locked, time of the last screen-off), plus a screen-off receiver
  registered while the Focus guard service runs.
  - At the moment of leaving, if the screen is already off or locked, plan nothing.
  - When the screen turns off while a ladder is planned, Dart cancels it.
- Limit: the plugin schedules the notifications through its own alarms, which native code cannot
  hold back at the last second. When Android has frozen the process (no guard service), the
  screen-off event cannot cancel an already planned notification. This is the same limit as ADR-0017.
  It does not need a new permission, so it is not a stop; the lead may still prefer to schedule the
  ladder natively (Q3).

## R4. Detecting a swipe-away (the brief says "vuốt bỏ")

`flutter_local_notifications` calls back only for taps, not for dismissals. Option chosen: at the
next app open (and when the ladder timer wakes while the process lives) compare the nudges that
were delivered with `getActiveNotifications()`; a delivered nudge that is no longer there and was
not tapped counts as swiped away. This is an approximation (a nudge cleared with "clear all" also
counts, and Android may not list notifications after a reboot). A native delete intent would be
exact but needs a custom notification layer in Kotlin (Q3).

## R5. Exact alarms and Play policy

- `SCHEDULE_EXACT_ALARM` is denied by default for new installs on Android 14+
  ([Android 14 behaviour change](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)); the
  user must grant it in system settings.
- `USE_EXACT_ALARM` is granted at install but, per secondary sources, Google Play limits it to
  alarm-clock and calendar apps; I could not open Play's own policy page, so this is **not
  confirmed**. A study nudge app is neither, so this spec does not use it.
- Decision: no exact alarm. Part B's send time and the ladder times can be a few minutes late; the
  copy never names a time. Same as ADR-0006, ADR-0014 and ADR-0017.

## R6. Notification ids and channels

- Ladder: 7001–7005 (extends 7001–7003). Part B: 7101–7199, enough for three days. Plan reminders
  keep 8000–8099, study reminders stay below 1000. `LocalDijiNotifications.cancelAll` must cancel
  the new ranges too.
- A channel's importance cannot be raised after it is created, so the new channels get new ids:
  `diji_persistent` and `diji_daily`, both high importance, with a visibility that hides content on
  a locked screen.

## R7. Part B planning model

- Pure function `DijiDailyPlan.plan(now, lastOpen, tasksFor(date), settings, goal)` returns the
  notifications for the next 3 days (today's remaining ones included).
- Tasks of a future day come from the habit schedule (`habit_schedule`), ticked counts for today
  only; so tomorrow's text speaks of how many tasks are planned, never of ticked ones.
- Re-plan on: app open, a tick or untick, a task added or removed, a settings change.
- Three days without an open: the plan has no entries after day 3, so Dizzy stops without any
  extra rule. An app open brings it back.
- "Swiped three in a row": needs the same detection as R4. Counters live in the profile box.

## R8. Copy bank

- One file, `lib/l10n/diji_copy.dart`, three tones × situations × at least six variants, slots
  `{chuỗi}`, `{việc}`, `{đã xong}`, `{môn}` and, only if present, the inspiring person's name.
- Rotation: remember the last index per situation, never repeat it twice in a row (stored in the
  profile box, not synced).
- Tests: forbidden-word list, maximum length (title 40, body 110 characters), slot present or not,
  every variant exists in all three tones.
- The bank is shown to the lead before any screen is built (stop 2).

## R9. Measurements, local only

Per ladder step: delivered, returned within 10 minutes (yes/no), answered by button. Plus "Dizzy
turned off" with the date. Stored as a short capped list in the profile box under a new key with
defaults; never synced, exported or sent. Cleared with the profile data.

## R10. iOS

The product is Android only (ADR-0001). If iOS were supported: at most 64 scheduled local
notifications per app, so the three-day horizon of part B fits but the ladder and part B together
may not; iOS cannot tell which app is in front or whether the screen is locked, only that the app
went to the background; no notification actions that open a screen without a category set-up. The
settings hide all of it, as in spec 032.

## Questions for the project lead

1. **ADR numbers.** Spec 036 planned an "ADR-0021" at its stop 2. I use 0021 and 0022 here as you
   asked. Is it right that spec 036 takes 0023?
2. **The owl.** The canvas is not readable here. Is the new Dizzy an owl replacing the current
   mascot, or the same Dizzy with three faces? Please export the four boards (PNG or SVG) into
   `design/redesign-2026-11/screens/` before the interface work.
3. **Screen lock and swipe detection.** Two ways: (a) as in R3 and R4, Dart plus a small native
   method, no new permission, approximate and weaker without the guard service; (b) schedule and
   dismiss-detect natively in Kotlin, exact but a bigger native layer, outside the package you
   asked me to use. I recommend (a). Agree?
4. **Rest days.** There is no rest-day setting. Use only "Hôm nay đừng nhắc nữa", or add a weekly
   rest-day choice (new setting, small screen)?
5. **Who may be Persistent?** The tone is never the default. For university students may the
   onboarding of spec 036 preselect it, or stay "Nhẹ nhàng" for everyone until they choose?
6. **Evening nudge near a goal** replaces the 60-minute follow-up only when the goal is within how
   many days? I propose 14 (the sample says 12 days to the midterm).
7. **Streak wording** (step 2) reads the habit streak. If the streak is 0, Dizzy says something else
   (a fresh-start line). Is that right?
8. **The 8 per day cap** counts ladder nudges only; part B has its own 2. Tell me if you want one
   shared cap.
