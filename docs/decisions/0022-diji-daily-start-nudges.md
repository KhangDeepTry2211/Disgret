# ADR-0022: Dizzy's daily start nudges outside a Focus session

- Status: **Accepted** (approved by the project lead on 2026-12-06)
- Date: 2026-12-06
- Amends: ADR-0017 (nudges only inside a Focus session), ADR-0003/0015 (where the one clip may be
  opened from)
- Naming: the mascot's display name is **Dizzy** (an anglerfish with four faces: normal, alert, happy,
  asleep). Existing identifiers (`DijiView`, `DijiSettings`, `DijiConfig`, file names, storage keys)
  keep the old spelling for now; a separate chore branch renames them after the open branches merge.
  New UI text, the copy bank and new documents use "Dizzy". Spec 036 takes ADR-0023.
- Related: ADR-0006 (reminder notifications), ADR-0014/0017 (inexact alarms), ADR-0018, spec 033,
  spec 037

## Context

ADR-0017 fixed "only in a Focus session" as a rule. The students who need Dizzy most (scenario S1,
hard to start) are not in a session yet. The lead wants a daily nudge that needs no session, no
timetable and no fixed study hours.

## Decision

- An optional feature, **off by default**, switched on in onboarding (spec 036) or in Cài đặt >
  Dizzy. Its preview ("Xem thử") sends a sample 5 seconds later.
- **What the text depends on: today's tasks** from the habit tracker (how many, how many ticked) and,
  for the evening nudge, the days left to a semester goal (spec 033). A task with a due date has a
  date, never a time. No timetable, no typed study hours.
- **When it is sent**: at the time of day taken from the student's effective study window (the
  onboarding answer). If none exists Dizzy asks once on Hôm nay and plans nothing until answered.
  The effective window is the student's own choice; nobody is preselected by school level. Android may deliver an inexact alarm a few minutes late; the text never names a time.
- **At most two a day**: a morning nudge, and either a follow-up 60 minutes later if no task was
  ticked, or one evening nudge near a semester goal (a goal whose date is within 14 days). Never more than two in total.
- **Silence**: every task of today ticked; an intentional break running; the day muted ("Hôm nay
  đừng nhắc nữa", the only mute; no weekly rest day); quiet hours 22:00 to 07:00; and a day on which Dizzy already put itself to sleep
  (ADR-0021 step 5).
- **It stops by itself**: on every app open Dizzy plans the next three days only, so after three
  days without opening the app nothing is left to fire. Three nudges swiped away in a row cut it to
  one a day for a week.
- **Re-planning**: on app open, and again whenever a task is ticked, added or removed or a setting
  changes. The content is chosen when planned, from the data of that moment.
- **Buttons**: "Coi việc hôm nay" (opens today's list) or "Mở kế hoạch" (opens the plan or the
  semester goal), and "Nhận động lực". There is **no "Để sau"**: swiping the notification away is
  the way to skip. The word "Lý do" is never shown.
- **"Nhận động lực"** opens **exactly one clip** for the student's reason, through the same route as
  Dizzy's clip after a distraction. ADR-0003/0015 are amended only in this way: that one-clip route
  may be opened from a Dizzy notification **without a running session**; the limit of one clip, no
  swipe, no second clip and the closing screen stay. After the clip the student returns to Hôm nay.
- **Privacy on the lock screen**: the notification's visibility is private; the public line is
  generic ("Dizzy có 1 động lực cho bạn"), and task or subject names are never in the text.
- Decision of the project lead (2026-12-06): on a locked screen the system's default "content hidden" line is kept; no native code for a custom public text.
- Screen text on the lock screen is generic; the design sample that shows a streak count and the
  reason name in a notification applies to an unlocked device only (open point for the lead).
- Nothing is sent anywhere; no new permission (`POST_NOTIFICATIONS` already exists); no exact alarm.
- Channel `diji_daily` (high importance), ids 7101–7199. The ladder (ADR-0021) uses 7001–7005, plan
  reminders 8000–8099; `cancelAll` for Dizzy cancels only its own ranges.
- Measurements, local only: for each nudge, whether a task was ticked or a session started within
  60 minutes, and whether the student turned the feature off.

## Consequences

- A second way into the clip, reached from the notification. A student could press "Nhận động lực"
  every day; the clip is still one and bounded, and the feature is capped at two nudges a day.
- Plan reminders (spec 033) and the evening nudge can both want the evening: the evening nudge
  replaces the plan reminder of the same day, so the student never gets three in a day from Dizzy
  outside sessions (this is a rule in `DijiDailyPlan`, to be tested).
- When the student does not open the app for three days, Dizzy stops; a returning student gets
  nothing "to catch up".

## Constitution check

Principle I: scenarios S1 and S3, R2.2; one clip, no feed, one primary action on each screen.
Principle II: no data leaves the phone; no new permission. Principle III: new keys with defaults.
Principle IV: widgets use providers, notifications stay behind the service. See
`specs/037-diji-persistent-nudges/constitution-proposal.md`.
