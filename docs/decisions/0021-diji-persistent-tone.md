# ADR-0021: Dizzy's persistent tone after leaving Focus

- Status: **Accepted** (approved by the project lead on 2026-12-06)
- Date: 2026-12-06
- Amends: ADR-0017 (at most three nudges per session; two tones)
- Naming: the mascot's display name is **Dizzy** (an anglerfish with four faces: normal, alert, happy,
  asleep). Existing identifiers (`DijiView`, `DijiSettings`, `DijiConfig`, file names, storage keys)
  keep the old spelling for now; a separate chore branch renames them after the open branches merge.
  New UI text, the copy bank and new documents use "Dizzy". Spec 036 takes ADR-0023.
- Related: ADR-0003/0015 (one clip), ADR-0014 and ADR-0017 (inexact alarms, no new permission),
  spec 037

## Context

ADR-0017 gives at most three nudges in a session, five minutes apart, in two tones. Some students
leave Focus and never come back inside that time. The lead wants a third tone that keeps trying,
playfully and without blame, and always stops.

## Decision

- A third tone, **Kiên trì** (persistent), next to Nhẹ nhàng and Thẳng thắn. It is chosen by the
  student; it is never the default and nothing asks for or stores an age. Everyone starts on Nhẹ
  nhàng until they choose, including university students.
- Five steps after leaving a Focus session, counted from the moment of leaving (not from the
  threshold of the other tones): **+2, +5, +8, +12, +20 minutes**.

  | Step | Content | Buttons | Face |
  |---|---|---|---|
  | 1 | a light nudge | Quay lại học (or Về học 5 phút); Nghỉ có chủ đích | normal |
  | 2 | the day streak (says "bắt đầu lại" when the streak is 0) | same | alert |
  | 3 | exactly one clip chosen for the student | Xem 1 clip; Về học | alert |
  | 4 | the ask drops to 2 minutes | Học 2 phút; Mình cần nghỉ | alert |
  | 5 | Dizzy goes to sleep, nothing more that day | Mở Focus | asleep |

- Caps, constants in `DijiConfig`: **5 per session** and **8 per day** (the ladder only; part B of
  spec 037 has its own limit in ADR-0022). Quiet hours, late-night sleep advice, the mute day and
  the intentional break of ADR-0017 still win over any step.
- **Two swipes away in a row** and the tone goes back to Nhẹ nhàng from the next day; Dizzy tells
  the student once, kindly. A swipe is detected, without a new permission, by comparing delivered
  nudges with the active notifications at the next app open (an approximation, stated in the
  documentation).
- **Returning cancels everything**: coming back to the app or pressing a return button cancels the
  pending and the shown nudges.
- **A locked or switched-off screen is not a distraction.** A new `focus/native` method reports the
  screen state; nothing is planned when the screen is off at the moment of leaving, and a plan is
  cancelled when the screen turns off while the app process lives. When Android has frozen the
  process (Reset break's foreground service not running) an already planned nudge cannot be
  cancelled; this is recorded as a known limit, with the same cause as ADR-0017's late alarms.
- The clip of step 3 is the recommender's one clip, as in ADR-0003/0015: no second clip, no swipe,
  and the same closing screen.
- Delivery stays as in ADR-0017: inexact alarms of `flutter_local_notifications`, an in-app timer
  while the process lives, **no `SCHEDULE_EXACT_ALARM`, no `USE_EXACT_ALARM`** (Google Play limits
  the latter, I could not confirm its wording; a study app would not qualify), no new permission.
- A new high-importance channel `diji_persistent` (a channel's importance cannot be raised later)
  that hides content on a locked screen.
- Measurements stay on the phone: for each step, whether the student returned to study within 10
  minutes, and whether they turned Dizzy off. Nothing is sent, synced or exported.
- Settings keys are new, with defaults, in the profile box, and are not on the ADR-0013 sync list.

## Consequences

- More notifications per session than ADR-0017 allowed, but only for students who choose the tone,
  with hard caps and a back-off. The experiment (R2.1) can compare tones.
- Weaker guarantees on phones with aggressive battery savers; untested on a real phone.
- iOS (unsupported): 64 scheduled notifications at most, and only "app went to the background" is
  known, so the lock rule cannot work there.

## Constitution check

Principle I: still one clip, no feed, no second entry into a session (every button returns to the
running session or rests). Principle II: nothing leaves the phone, no new permission. Principle III:
new keys have defaults. The limits are written into constitution 3.1.0 (applied on the 037
branch; see `specs/037-diji-persistent-nudges/constitution-proposal.md`).
