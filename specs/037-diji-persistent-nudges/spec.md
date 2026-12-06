# Feature Specification: Dizzy persistent nudges

**Feature Branch**: `feature/037-diji-persistent-nudges` (from `integration/2026-12`)

**Created**: 2026-12-06

**Status**: ADR-0021, ADR-0022 and constitution 3.1.0 approved 2026-12-06; waiting for the copy bank
(stop 2)

**Naming**: the mascot is now called **Dizzy** (anglerfish; faces normal, alert, happy, asleep). Code
identifiers (`DijiView`, `DijiSettings`, `DijiConfig`, file names, storage keys) and this branch's
name keep "Diji" until a separate chore branch renames them. Spec 036 takes ADR-0023.

**Input**: The lead's brief of 2026-12-06 and the boards `DijiOwlLadder`, `DijiOwlLock`,
`DijiOwlBuild`, `DijiStart` on the canvas "DisGret – Trang chủ (UI mới)". The four design images are in
`design/redesign-2026-11/screens/` (`Dizzy-*.png`). Every sentence of copy in them is a draft for
the lead; where an image disagrees with an approved decision, the decision wins (see plan.md).

**Scenarios and criteria**: part A serves **S2** (distracted mid-session), criterion R2.1 in the
experiment (return within a short time after leaving). Part B serves **S1** (hard to start) and
**S3** (keeping it up over several days), criterion R2.2 (start within 10 minutes of the planned
time).

## Goal

Dizzy reminds more often and keeps trying, like the owl of a language app, but is playful, never
blames and always stops. Two features, both off until the student turns them on:

- **A. "Kiên trì" tone** while a Focus session is left (next to "Nhẹ nhàng" and "Thẳng thắn").
- **B. Daily start nudges** that need no Focus session, based on today's tasks.

## Decisions taken by the brief (not open)

1. No fixed timetable and no study hours typed by the student. Part B text depends on TODAY'S TASKS
   (how many, how many ticked), taken from the habit tracker. A task with a due date has a date
   only, never a time.
2. The time a nudge is SENT comes from the student's effective study time window (the onboarding
   answer). Until it exists Dizzy asks once, on Hôm nay.
3. Local notifications only, with the package the repository already uses
   (`flutter_local_notifications` 22.0.0). No new package, no network, no server.
4. Nothing about nudges is ever sent anywhere. The measurements stay on the phone.
5. No age is asked or stored. A student never gets the Persistent tone unless they pick it.

## User Scenarios & Testing

### User Story A1 - The ladder after leaving Focus (Priority: P1)

With tone "Kiên trì" and a running session, the student leaves DisGret. Dizzy plans five
notifications at **+2, +5, +8, +12 and +20 minutes** after leaving (real time; demo mode runs them
three times faster). Dizzy's face changes with the step: normal, alert, alert, alert, asleep.

| Step | At | Says | Buttons | Dizzy |
|---|---|---|---|---|
| 1 | +2 | a light nudge | "Quay lại học" or "Về học 5 phút"; "Nghỉ có chủ đích" | normal |
| 2 | +5 | the day streak | same as step 1 | alert |
| 3 | +8 | exactly one clip that suits the student (ADR-0003 and ADR-0015, as today) | "Xem 1 clip"; "Về học" | alert |
| 4 | +12 | lowers the ask to "học 2 phút" | "Học 2 phút"; "Mình cần nghỉ" | alert |
| 5 | +20 | Dizzy goes to sleep; nothing more that day | "Mở Focus" | asleep |

**Acceptance Scenarios**:

1. **Given** tone Persistent and a running session, **When** the student leaves, **Then** five
   notifications are planned at the five times above and no other.
2. **Given** step 3, **Then** the clip is the one the recommender picks for this student; there is
   never a second clip in the ladder or after it.
3. **Given** the student returns to DisGret, or taps "Quay lại học" / "Về học" / "Học 2 phút",
   **Then** every pending and shown nudge is cancelled and counted as answered.
4. **Given** step 5 was delivered, **Then** Dizzy sends nothing more that day, in or out of sessions
   (part B included).
5. **Given** five were delivered in one session, or eight in one day, **Then** no further one is
   planned. Both numbers are constants in one file (`DijiConfig.maxPerSession` = 5,
   `maxPerDay` = 8).
6. **Given** the student swipes away two nudges in a row, **Then** the tone goes back to "Nhẹ
   nhàng" from the next day, and Dizzy says so once, kindly, the next time the app opens.
7. **Given** a time inside quiet hours, an intentional break, a finished session, Dizzy off or muted
   today, **Then** no nudge (as today, spec 032). Late night (01:00–05:00) gives the sleep advice
   instead of the step.
8. **Given** the screen is locked or turned off, **Then** that is not a distraction: nothing is
   planned, and a plan made earlier is cancelled while the app process is alive (research.md R3).

**Independent test**: with demo mode on, leave a session and read the five notifications in order,
then return and see none left.

### User Story B1 - A start nudge every day, without a session (Priority: P1)

With "Nhắc bắt đầu mỗi ngày" on, Dizzy sends at most **two** notifications a day: one in the morning
at the student's send time, and one more 60 minutes later if no task was ticked. The second may be
swapped for one evening nudge near a semester goal; never more than two in total.

| Situation (read when planning) | Notification (draft) | Buttons |
|---|---|---|
| Morning, there are tasks | "Dizzy có 1 động lực cho bạn hôm nay. Hôm nay bạn có 3 việc, chưa xong việc nào" | "Coi việc hôm nay" (opens today's list); "Nhận động lực" (opens exactly one clip for the student's reason) |
| Morning, no tasks | "Hôm nay chưa có việc nào, Dizzy gợi ý luôn. Thêm 1 việc nhỏ, làm xong thì tick nhé" | "Mở kế hoạch"; "Nhận động lực" |
| 60 minutes later, nothing ticked | "Dizzy vẫn ở đây nè. Còn 3 việc chưa tick" | as the morning one |
| Evening near a goal | "Còn 12 ngày đến giữa kỳ. Hôm nay xong 1 trên 3 việc." | "Mở kế hoạch"; "Nhận động lực" |

"Mở kế hoạch" opens the plan screen or the semester goal. There is **no "Để sau" button**: to skip,
the student swipes the notification away. The word "Lý do" never appears on a notification.

**Acceptance Scenarios**:

1. **Given** the feature on, **When** the app is opened, **Then** the notifications of the next
   three days are planned again from today's data.
2. **Given** the student ticks a task, **Then** the remaining nudges of today are planned again
   (the follow-up disappears when every task is ticked).
3. **Given** every task of today is ticked, an intentional break is running, the student muted the
   day, or the time is in quiet hours (22:00–07:00), **Then** no nudge.
4. **Given** the app was not opened for three days, **Then** nothing is planned beyond those three
   days, so the nudges stop by themselves.
5. **Given** three nudges in a row were swiped away, **Then** Dizzy sends one a day for the next
   week, then goes back to two.
6. **Given** the send time is unknown, **Then** Dizzy asks once on Hôm nay ("Bạn học hiệu quả nhất
   lúc nào?") and plans nothing until the student answers; skipping the question keeps it off.
7. **Given** "Xem thử", **Then** a sample notification arrives after 5 seconds, for the chosen tone
   and for part B.

### User Story AB1 - Settings, preview and permission (Priority: P2)

Cài đặt > Dizzy gets: the tone with a third choice "Kiên trì" (a short line says what it does and
that it stops), the switch "Nhắc bắt đầu mỗi ngày", the send time (or "Dizzy hỏi trên màn Hôm
nay"), "Xem thử" for each tone, and the notification permission request with a truthful privacy
sentence. Everything is off by default; the choices are saved on the phone and never synced.

**Acceptance Scenarios**:

1. **Given** a student who never touched Dizzy's settings, **Then** the tone is Nhẹ nhàng and part B
   is off.
2. **Given** "Xem thử" for Kiên trì, **Then** the five steps arrive 5 seconds apart, in order,
   with the step's face and buttons.
3. **Given** notifications are refused, **Then** the settings explain it and open the system
   settings; the in-app sheet on return still works (spec 032).

### Edge Cases

- A tapped button after the process was killed opens the right screen (today's list, plan, clip,
  Focus) and invents no session.
- Android may deliver an inexact alarm some minutes late; the copy never states an exact time.
- Phones with aggressive battery savers (Xiaomi, Oppo) may delay or drop the alarms; not tested on
  a real phone.
- Time zone or clock changes: the next app open plans again.
- Reset break's foreground service, when running, keeps the process alive; without it the swipe
  and screen-lock rules are weaker (research.md R3, R4).

## Requirements

- **FR-001**: The ladder, caps, quiet hours, silence rules, swipe rules and the three-day horizon
  MUST be pure functions with their constants in `diji_config.dart`, one unit test per rule.
- **FR-002**: Every sentence Dizzy can say lives in ONE file (`lib/l10n/diji_copy.dart`), Vietnamese,
  three tones, with the slots `{chuỗi}`, `{việc}`, `{đã xong}`, `{môn}`; at least six variants for
  every situation, chosen by rotation (never the same one twice in a row). A test blocks the
  forbidden words and sentences that are too long.
- **FR-003**: Copy MUST be playful and never blame, threaten, mention grades or exam
  consequences, compare with friends or mock the student. A famous person's name appears only when
  the student typed it (kept on the phone).
- **FR-004**: At most one clip per notification action, from the recommender, with no second clip
  and no swiping (ADR-0003, ADR-0015, ADR-0022).
- **FR-005**: Settings use defaults for missing or unknown values (constitution III). The new keys
  are not in the ADR-0013 sync list.
- **FR-006**: No new Android permission and no exact alarm (ADR-0014, ADR-0017); a nudge may come a
  few minutes late. Notification text on a locked screen MUST not show task or subject names.
- **FR-007**: Measurements (did the student return to study within 10 minutes of each step; did
  they turn Dizzy off) are stored in the profile box, are not synced, are not exported and are
  cleared by "Xoá toàn bộ dữ liệu" and by sign-out.
- **FR-008**: Dizzy adds or removes no pearls (as FR-004 of spec 032).
- **FR-009**: Dizzy's four faces (normal, alert, happy, asleep) go through the existing `DijiView`; art follows
  ADR-0016.
- **FR-010**: Web and iOS: the Android-only parts are hidden. iOS limits (64 pending notifications,
  only knows the app went to the background) are written in `docs/architecture/`.

## Success Criteria

- **SC-001**: Every acceptance scenario above has a passing test.
- **SC-002**: Light and dark reference pictures exist for Cài đặt Dizzy and the preview screen.
- **SC-003**: On the emulator each tone's preview shows its notifications, each button opens the
  right screen and returning cancels the rest.
- **SC-004**: Locally, "returned within 10 minutes" and "turned Dizzy off" are recorded and can be
  read in a test.

## Out of scope

Exact alarms, a timetable, study hours typed by the student, any model or server, social
comparison, new Reel clips, the Dizzy-led onboarding itself (spec 036, which will set the same
settings keys), real-phone battery tests.

## Open questions for the project lead

All eight questions in `research.md` were answered on 2026-12-06: 036 takes ADR-0023; Dizzy is the
anglerfish with four faces; native method without a new permission, limits documented; only "Hôm nay
đừng nhắc nữa" (no weekly rest day); everyone defaults to Nhẹ nhàng; evening nudge within 14 days
of a goal; streak 0 says "bắt đầu lại"; the two caps (5 per session, 8 per day) stay separate.
