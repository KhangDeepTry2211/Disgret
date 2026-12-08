# Feature Specification: DisGret web version (v1)

**Feature Branch**: `feature/038-web-version`

**Created**: 2026-12-06

**Status**: Approved by the lead on 2026-12-06 with the decisions recorded below

**Input**: User description: "DisGret web v1: a desktop-first web app with the five tabs
(Trang chủ, Focus, Kế hoạch, Thống kê, Bạn bè), a shop reached from the pearl balance, Dizzy
reacting when the student comes back to the Focus tab, friend moments (photos that last 24 hours),
and groups with pre-set achievements claimed with a grade-sheet photo and approved by group
admins. Design source: `design/redesign-2026-12/web/*.png` (39 boards, light and dark).
Behaviour rules: `DisGret-web-v1-prompt.md`."

## Context

DisGret helps students **start** studying and **come back** after a distraction (scenarios S1, S2,
S3 of the constitution). The Android app already has habits, Focus, Reset Break, Dizzy, reels,
goals, pearls and a friend photo feature (spec 034, ADR-0019). The web version brings the same
product to a browser and adds a group layer. Phone and web stay one product: the same account, the
same data, the same rules.

A web page cannot draw over other tabs or apps, so the web "Dizzy appears" moment happens **when
the student returns to the tab**. This spec never promises more than that.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See today and start studying from the browser (Priority: P1)

A student opens DisGret on a laptop, sees what is left today, the streak and the week, ticks a
task or starts a Focus session from a task, and the numbers on screen match what is stored.

**Why this priority**: Starting is the first scenario (S1). Without Today, Focus, Plan, Stats and
the shell there is no web product.

**Independent Test**: Open the web app signed out, add a task, start and finish a Focus session,
tick a task; Today, Plan, Stats and Sổ theo dõi show the same data after a reload. Works in
light and dark.

**Acceptance Scenarios**:

1. **Given** a plan with 5 tasks and 3 done, **When** the student opens Trang chủ, **Then** it
   says "Còn 2 việc nữa là xong hôm nay", shows 3/5, the streak and focus minutes, and no
   course-attendance card.
2. **Given** a task, **When** the student presses "Bắt đầu Focus" on it, **Then** the Focus screen
   opens with the real timer, and pause, resume and finish work; the elapsed time survives a reload.
3. **Given** the student ticks a habit on Today or Focus, **When** they open Sổ theo dõi, **Then**
   today's cell is already filled; a missed day shows a cross, an unfinished today an open circle.
4. **Given** stored sessions, **When** the student opens Thống kê, **Then** every figure can be
   recomputed from stored sessions; a figure that cannot be measured is not shown.
5. **Given** the student earned pearls by behaviour, **When** they open Cửa hàng from the pearl
   balance, **Then** they can unlock environments, colours and accessories they can afford, see
   how many pearls are missing otherwise, and never lose a purchase.

---

### User Story 2 - Dizzy meets the student on return (Priority: P1)

During a running Focus session the student switches to another tab. The tab title and icon show
that Dizzy is waiting. On return after a grace period Dizzy's face appears over a dimmed page with
the measured time away and two choices: one motivational reel then back, or back to study.

**Why this priority**: This is the web answer to scenario S2 and the core of the design (boards
WebReturn, WebAngry, WebExpr).

**Independent Test**: Start Focus, hide the tab for a minute, come back: the overlay shows the
real minutes and seconds away, the Focus timer kept running, and the chosen action is logged
locally.

**Acceptance Scenarios**:

1. **Given** a running session, **When** the tab is hidden, **Then** the tab title and icon change
   and are restored on return; nothing is read from other tabs.
2. **Given** an absence longer than the grace period, **When** the student returns, **Then** Dizzy
   shows an expression chosen by the time away, "Bạn đi mất {m} phút {s} giây", and the remaining
   Focus time, with "Xem reels lấy động lực" and "Quay lại học".
3. **Given** the overlay is open, **When** the student presses Escape or "Quay lại học", **Then**
   it closes, keyboard focus goes back to the timer, and the event (start, seconds, level shown,
   action picked) is saved on the device with no content or addresses.
4. **Given** "Xem reels lấy động lực", **When** it is chosen, **Then** exactly one clip plays and
   the student lands back in Focus.
5. **Given** reduced motion is on, **When** Dizzy appears, **Then** it shows its final frame with no
   movement.
6. **Given** the student never granted notifications, **When** they leave the tab, **Then** no
   permission prompt appears; permission is asked only from a button in settings.

---

### User Story 3 - Share a moment with friends (Priority: P2)

A student takes or picks a photo, gets a label from a saved Focus session (FR-041), chooses who
sees it (all friends, one friend, some friends) and sends it. Friends see it for 24 hours.

**Why this priority**: The social layer is what the web adds; it builds on the existing friend
feature, so it follows the core screens.

**Independent Test**: Two accounts that are friends: one posts a photo; the other sees it in the
feed with the real Focus label and no like counts; after 24 hours it is gone.

**Acceptance Scenarios**:

1. **Given** two friends, **When** one posts, **Then** only chosen friends see it, the Focus label
   comes from a real session and cannot be edited, and there are no public counts.
2. **Given** a photo older than 24 hours, **When** the feed loads, **Then** it is not shown even if
   it has not been deleted yet.
3. **Given** no camera or no permission, **When** the student opens the capture window, **Then**
   picking a file still works.
4. **Given** the existing consent, report and block rules of the phone app, **When** the student
   uses friends on the web, **Then** the same rules apply (13-or-older consent, report, block).

---

### User Story 4 - Groups with pre-set achievements (Priority: P2)

A group admin creates a group, sets achievements with an accessory each, and invites members.
A member enters grades, attaches a redacted photo of the grade sheet and claims; an admin who is
not the claimant checks the photo against the entered grades and approves or rejects with a reason.
Approval gives the title and item and shows an award card to the winner's audience.

**Why this priority**: It is the second half of the social layer and the most sensitive; it comes
after friends so the shared rules and data are proven first.

**Independent Test**: With a group of three accounts: create, join, claim, review as another
admin, approve; the title appears on the profile, the item can be worn, the proof photo is gone.

**Acceptance Scenarios**:

1. **Given** a group, **When** a member opens it, **Then** they see achievements as in progress,
   eligible or got; they can claim but cannot create or edit any.
2. **Given** entered grades, **When** the student adds subjects, **Then** the credit-weighted
   average is computed and shown as "kết quả bạn nhập, chưa được duyệt"; send stays disabled until
   a photo is attached.
3. **Given** a claim, **When** a non-claimant admin opens it, **Then** they see the redacted photo
   beside the entered grades, must tick "Điểm trong ảnh khớp với điểm đã nhập" to approve, or pick
   a reason to reject; the claimant never sees the review of their own claim as an admin.
4. **Given** an approval or rejection, **When** it is saved, **Then** the proof photo is deleted
   in the same step; a rejection shows the reason to the claimant.
5. **Given** a group, **When** anyone looks for chat or photo posting, **Then** none exists.

---

### User Story 5 - Account, settings and honest states (Priority: P2)

The student signs in (optional; the app works without an account), keeps data in sync with the
phone, and sets name, theme, reduced motion, away-detection thresholds and sign out. Every screen
has loading, empty, error and offline states.

**Why this priority**: Needed so the social features have identities and so the product is usable
on bad networks; local-first is a constitution rule.

**Independent Test**: Go offline: Today, Focus, Plan, Stats and Cửa hàng still work; social
screens say they are offline and keep what is on screen; coming back online syncs.

**Acceptance Scenarios**:

1. **Given** no account, **When** the student uses the web app, **Then** all local features work
   and the Bạn bè tab explains it needs sign-in.
2. **Given** the OS prefers dark or reduced motion, **When** the app opens for the first time,
   **Then** it follows both; the choice persists afterwards.
3. **Given** a window narrower than 900 px, **When** the app opens, **Then** the nav moves to a
   bottom bar and columns stack, reusing the same cards.

### User Story 6 - First run on the web (Priority: P2, phase 8, S1 and S3)

On the first open a student is welcomed by Dizzy, says what they are working toward and how long
they study a day, answers the phone's motivation questions, sees a first plan and lands on Trang
chủ. The lead approved the screens on 2026-12-08.

**Acceptance Scenarios**

1. **Given** a browser that never finished or skipped the introduction, **When** the app opens at
   its start address, **Then** the introduction is shown; other addresses open as asked.
2. **Given** the introduction is open, **When** the student presses "Bỏ qua", **Then** Trang chủ
   opens, nothing is saved to the profile, and it is not shown again by itself.
3. **Given** a reload or a skip in the middle, **When** the introduction is opened again, **Then** it
   continues at the same step with the same answers.
4. **Given** a finished introduction, **When** it is redone from Cài đặt and left before the end,
   **Then** the profile is unchanged.
5. **Given** a student who finished it on the phone and signs in, **Then** the web does not ask again.
6. **Given** a skipped introduction, **Then** Trang chủ shows a small card with "Làm tiếp"; once
   closed it stays hidden until the introduction is opened from Cài đặt.

### Edge Cases

- The tab is hidden for less than the grace period: nothing appears.
- The window loses the focus for less than the grace period: nothing is counted or logged.
- The session ends or is paused while the tab is hidden: no overlay on return; time away is still
  logged only if a session was running.
- The clock jumps or the laptop sleeps: time away is clamped to the real session duration.
- A student has no friends yet, no group yet, no pending claims: dedicated empty states.
- A claim is sent twice, or an admin is the only admin: the second claim is refused; the group
  warns when fewer than two admins exist.
- A photo is larger than the limit: it is re-encoded; if it still does not fit it is refused with
  a message.
- Reels cannot load (offline): Dizzy offers only "Quay lại học".
- Notification permission is denied or the browser has none: the tab title and icon still work.

## Requirements *(mandatory)*

### Functional Requirements

**Shell and design**

- **FR-001**: The web app MUST provide five tabs (Trang chủ, Focus, Kế hoạch, Thống kê, Bạn bè),
  a pearl balance that opens Cửa hàng, settings, avatar with streak, and a light/dark toggle, as in
  the boards; below 900 px the nav becomes a bottom bar.
- **FR-002**: Light "fog" and dark "abyss" themes MUST both exist for every screen; the theme
  follows the OS on first run and then persists.
- **FR-003**: Text MUST be Vietnamese and render all diacritics in the display and body fonts,
  which are bundled so the app works offline.
- **FR-004**: Every control MUST have a Vietnamese label, a visible focus ring, work by keyboard,
  and never rely on colour alone; contrast MUST be checked in both themes.
- **FR-005**: Motion MUST follow the project's motion rules (press feedback, only transform and
  opacity, nothing for high-frequency actions) and MUST stop when reduced motion is on.
- **FR-006**: Dizzy MUST appear with seven expressions (calm, surprised, annoyed, angry, sad,
  cheer, sleep) and the accessories bow, glasses, graduation cap and headphones.

**Core screens (local first)**

- **FR-010**: Today, Plan, Focus, Stats and Sổ theo dõi MUST use the same data and rules as the
  phone app; no business rule is duplicated.
- **FR-011**: Every number shown MUST be measurable from stored data; anger level is an
  expression, never a score.
- **FR-015**: "Tập trung thật" MUST be the time during sessions the student was not away (FR-020)
  divided by the total session time; "Rời Focus mỗi giờ" MUST be the count of away events longer
  than the grace period divided by session hours. Both come from the local away log and show
  "Chưa đủ dữ liệu" below 3 sessions.
- **FR-012**: Sổ theo dõi MUST show a monthly grid (habits by day, "Xong n/m", today highlighted,
  legend) filled automatically when a habit is ticked, plus "Phút tập trung mỗi ngày" with a goal
  line (FR-086) and "Cảm giác sau phiên học" (five levels chosen after each session), each with a
  table view.
- **FR-013**: Plan MUST NOT show the "x/y buổi tuần này" attendance line.
- **FR-014**: Cửa hàng MUST sell only with pearls earned by behaviour, keep purchases forever,
  explain how pearls are earned, and show states: in use, can buy, locked with price, not enough
  (with the missing amount). Group reward items are not sold.

**Dizzy on return**

- **FR-020**: Only while a Focus session runs, the app MUST detect leaving and returning, record
  when and for how long, and never read other tabs or windows. Away means the tab is hidden, or
  the tab is visible but its window has lost the focus (another screen or app) for longer than the
  grace period; a shorter blur is ignored completely, and so is a blur the app itself causes (its
  dialogs, the browser's permission question, a sign-in window).
- **FR-021**: While away it MUST change the tab title and icon; it MAY send one browser
  notification after a threshold only if the student granted it from a settings button.
- **FR-022**: On return after the grace period it MUST show Dizzy over a dimmed page without a
  card, expression chosen by time away, the measured time, the remaining Focus time and the two
  actions; Escape and "Quay lại học" close it and return focus to the timer.
- **FR-023**: Away events MUST be stored on the device only (start, seconds, level, action), with
  no content or URLs, and feed Thống kê; thresholds live in one configuration.
- **FR-024**: "Xem reels lấy động lực" MUST play exactly one clip then return to Focus. The clip
  comes from the existing reels library (spec 035) and the static clip host (ADR-0020), chosen by
  rule from the student's motivation reason (no model); no clip is bundled with the web build. If
  the host blocks the web (cross-origin rules), the overlay offers only "Quay lại học" and the
  problem is reported to the lead.
- **FR-025**: Away levels MUST be: under 1 minute surprised, 1 to 5 minutes annoyed, over 5
  minutes angry, with a grace period of 20 seconds before the overlay shows; all values live in
  one configuration file.
- **FR-026**: The Focus screen panel MUST promise only what the web does: the tab title changes
  while away, one optional browser notification (if the student allowed it), and Dizzy on return.
  It MUST NOT list timed reminders the web cannot send.

**Accounts and sync**

- **FR-030**: Accounts MUST stay optional; the web app uses the existing sign-in and sync rules and
  works offline.
- **FR-031**: A profile MUST hold display name, a unique handle and equipped accessories only.
  It is the ADR-0019 share profile (share name, username, invite code, Gret outfit) with its
  "13 or older" consent; no new record or field.
- **FR-032**: Web sign-up MUST first show what is stored and ask the ADR-0019 age question; an
  answer under 13 makes no account and saves nothing. A signed-in student MUST be able to sign out
  and to delete the account from the web (ADR-0013).

**Friends and moments**

- **FR-040**: Friends MUST be addable by handle, accepted and removed; consent, report and block
  from ADR-0019 MUST be kept.
- **FR-041**: A moment MUST be shown only to the friends chosen at posting, for 24 hours, with a
  Focus label generated from a real session and not editable; the client MUST hide expired moments
  even if deletion is late. The label follows spec 034 and constitution 3.2.0: a **saved** session
  of 5 minutes or more finished in the last 60 minutes, or a milestone reached today. The running
  session of the boards and its task name are not used (a habit's name never leaves the device,
  ADR-0019), and a photo cannot be sent without a label.
- **FR-042**: Photos MUST be resized and re-encoded in the browser (no EXIF or location) to the
  size limit of the storage decision before upload.
- **FR-043**: Reactions MUST be limited to three fixed choices ("Cháy quá", "Cổ vũ", "Giỏi") visible
  only to the photo's sender; there are no public counts or like numbers and no free-text message
  box in the feed (the boards will be updated to match).
- **FR-044**: The feed MUST show one page: the 20 newest moments of the last 24 hours from the
  chosen friends, ending with the closing card; it MUST NOT load more, refill itself or use live
  listeners, and it keeps what it loaded on the device. The limits of spec 034 apply on the web
  too: at most 30 friends and at most 10 moments a student can send per day.
- **FR-045**: Friends MUST keep the 13-or-older consent, report and block flows of ADR-0019, with
  screens designed in the same style as the boards and shown to the lead before they are final.
- **FR-046**: Moment images MUST be at most 200 KB.

**Groups and achievements**

- **FR-050**: A group MUST have a name, colour, join mode (invite only or link), a set of admins
  and achievements, each with a rule and an accessory reward; groups have no chat and no photo
  posting.
- **FR-051**: Only admins MUST create or edit achievements; members only claim.
- **FR-052**: A claim MUST hold the entered grades (subject, credits, grade), the computed
  credit-weighted average, a redacted photo, and a status (pending, approved, rejected, reason).
- **FR-053**: Only the group's admins MUST read a proof photo; the claimant MUST redact name and
  student number before sending; an admin MUST NOT review their own claim.
- **FR-054**: The proof photo MUST be deleted when the claim is decided, and also after a set time
  if it is never reviewed.
- **FR-055**: Approval MUST give the title and item, show them on the profile (worn or not) and
  create an award card in the feed for the winner's friends only. The "Mới nhận danh hiệu" panel
  on the group page stays visible to the group's members.
- **FR-056**: The app MUST say, where grades are entered and reviewed, that grades are
  self-entered and an admin check is a visual match, not proof of truth. It MUST NOT ask for a
  student ID or real name.
- **FR-057**: A group MUST have at least 2 admins before the first claim can be sent, and at most 5
  admins and 150 members in v1.
- **FR-058**: A claimant MUST be able to withdraw a pending claim; proof photos left pending MUST be
  cleaned when an admin opens the queue.
- **FR-059**: The proof photo MUST be at most 300 KB.
- **FR-064**: A group page MUST show its member count and no other count: not how many members hold
  a title and not how many claimed an achievement (lead, 2026-12-07; constitution 3.2.0). The
  boards' "107 người đã có danh hiệu" and "12 người đã săn được" are not built.
- **FR-065**: Leaving a group MUST delete the student's claims that earned nothing, with their
  photos. Deleting the account MUST remove the student's claims, titles, award cards and "Mới nhận
  danh hiệu" lines, also in groups left earlier where a title was earned.

- **FR-066**: Accepted friends MUST be able to open a student's profile and see their groups,
  title names, items and which are worn, and today's photos sent to them. They MUST NOT see grades,
  claims or proof photos, and nobody else MUST be able to read titles or the list of groups (lead,
  2026-12-07).
- **FR-067**: The top header lines of a chosen grade sheet MUST start covered. Before sending, the
  covered picture MUST be shown full size and the claimant MUST confirm each covered area. Areas
  MUST be addable, movable and resizable by mouse and by keyboard.
- **FR-068**: An admin MUST be able to reject with "Chưa che hết thông tin"; the photo is deleted at
  once and the claimant is told to cover more.
- **FR-069**: The documents friends read for the profile MUST hold only what it shows: no join time
  and no award time. The student's own page takes the join month from the group's member list (lead,
  2026-12-07; constitution 3.2.1).
- **FR-070**: The edge of a text field MUST have at least 3 to 1 contrast against its surface in
  both themes (WCAG 1.4.11), and the web build MUST NOT bundle or load the phone's font.

**Hardening**

- **FR-060**: Security rules MUST be tested on the emulator for: no reading others' moments, no
  approving own claim, no reading proof as a non-admin, no creating achievements as a member, no
  writing another user's titles.
- **FR-061**: Image data and grades MUST never be logged; no analytics, ads or third-party SDKs.
- **FR-062**: The app MUST NOT be deployed or published anywhere in this feature: no Firebase
  deploy and no preview channel. The work ends with a successful web build and a question to the
  lead.
- **FR-063**: The v1 backend MUST stay on the Spark plan: no Cloud Functions, no Cloud Storage, no
  TTL; approval runs as a batch on the admin's device, enforced by rules that check the admin's
  member record.

### First run (phase 8)

- **FR-071**: The introduction MUST use the phone's questions (`coreQuestions`), reel lengths,
  profile model and save steps; the web MUST NOT keep its own copy of them. The app question is
  Android only and is not asked.
- **FR-072**: The steps MUST be: welcome with an optional name; a first goal, the first daily task,
  its minutes and start time (only when the student has no goal); the motivation questions and the
  reel length; a first plan from the phone's `SessionPlan` rule.
- **FR-073**: Nothing MUST be written to the profile, goals or habits before the last step. The
  unfinished answers are kept in this browser only, are not on the sync allow-list and are removed
  at sign-out.
- **FR-074**: Skipping MUST NOT mark the introduction as done, so the phone still offers its own.
- **FR-075**: After a sign-up, the introduction MUST be offered if it is not done.
- **FR-076**: Cài đặt MUST offer to continue or redo it.
- **FR-077**: Every step MUST work by keyboard; step changes move with opacity and transform only,
  and not at all with reduced motion.
- **FR-078**: The web MUST NOT promise reminders or clips it cannot deliver.
- **FR-079**: While the introduction is skipped and not done, Trang chủ MUST show a dismissible
  card "Hoàn tất thiết lập để Dizzy gợi ý đúng động lực" with "Làm tiếp". A closed card stays hidden
  until the introduction is opened from Cài đặt. The choice stays in this browser. In the dark theme
  Dizzy's graduation cap MUST have a rim with at least 3 to 1 contrast against the night sea.
- **FR-080**: A step that is not a form MUST open with the keyboard on its heading, with no answer
  focused; focus rings show for keyboard focus only. The time of the first task MUST be typable, with
  the keyboard placed in the hour field when the dialog opens.

### Sổ theo dõi (phase 8, part C)

- **FR-081**: A saved Focus session MUST NOT offer "Lưu phiên" again, after a reload or a visit to
  another tab either, and saving a second time MUST NOT clear its rating or note. A session saved
  by itself (the tab was closed) offers "Lưu cảm giác" until the student adds a rating or a note.
- **FR-082**: A leave day (nghỉ phép) MUST be drawn differently from "Bỏ lỡ", have its own legend
  item and be left out of "Xong n/m".
- **FR-083**: The page MUST be named "Sổ theo dõi" everywhere and have its own address. Thống kê
  MUST reopen the section it was left on. Trang chủ and the Focus done screen MUST link to it.
- **FR-084**: A cell of the grid MUST be tickable for today and yesterday only. Every other cell is
  read-only and says why in a tooltip.
- **FR-085**: Earlier months MUST be reachable with "Trước" and "Sau" and with the left and right
  arrow keys, back to the first month that has data.
- **FR-086**: The goal line of the minutes chart, on the web and on the phone, MUST be the student's
  daily minutes goal, or 60 when there is none. The goal is set in the introduction or in Cài đặt
  ("Số phút mỗi ngày", 1 to 1440) and syncs with the account (ADR-0013 allow-list).
- **FR-087**: The charts MUST have axis arrows and, for minutes, value labels on the highest day and
  on today. The mood line MUST NOT connect across a day without a rating, and its table view MUST
  say why.
- **FR-088**: Enter in a text field of the time picker of the introduction MUST confirm it.
- **FR-089**: In a narrow window the habit names MUST stay in place while the days scroll, and the
  grid MUST open with today's column in view.
- **FR-090**: At a width of about 420 px no web page or dialog may cut or squeeze its content. Parts
  that share a line on wider windows stack; a chart with more weeks than fit scrolls sideways and
  opens at the latest week.

### Key Entities

- **Student profile**: display name, handle, equipped accessories, streak summary.
- **Friendship and request**: two students, status.
- **Moment**: owner, chosen audience, image, optional Focus label (minutes, subject), posted and
  expiry time.
- **Group, member, admin**: name, colour, join mode, role.
- **Achievement**: title, rule (count, average, all pass), threshold, accessory reward.
- **Claim**: claimant, achievement, entered grades, computed average, status, reviewer, reason.
- **Proof photo**: redacted image attached to one claim, readable by admins only, short-lived.
- **Title**: an approved achievement on a student's profile, with its item.
- **Away event**: start, seconds, level shown, action picked; stored on the device only.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new student can open the web app, add a task and start Focus in under 1 minute
  without an account.
- **SC-002**: After returning to the tab, the time away shown is within 1 second of the real time
  and the Focus timer shows no drift.
- **SC-003**: 100% of numbers on Today, Plan, Thống kê and Sổ theo dõi can be recomputed from the
  stored data in a test.
- **SC-004**: Every board in the design folder has an on-screen counterpart in light and dark, and
  every difference is listed in `ui-diff.md`.
- **SC-005**: All five security rules in FR-060 pass on the emulator; no test needs production.
- **SC-006**: Every screen can be used by keyboard only, and with reduced motion on nothing moves.
- **SC-007**: A claim is decided and its proof photo is gone in the same step in 100% of tested
  cases.
- **SC-008**: On a cold cache with Chrome DevTools throttling set to "Fast 4G" (9 Mbit/s down,
  170 ms round trip) at 1440×900, the Trang chủ heading is visible within 8 seconds of navigation
  (median of 5 runs, measured with Lighthouse or the Chrome performance panel), and within 2
  seconds on a repeat visit. The transfer size of the first load is at most 8 MB with compression
  on. The numbers are recorded in `specs/038-web-version/perf.md` in phase 7; no number is claimed
  before they are measured.

## Clarifications

Questions that came up while planning, with the answer in force. Answers marked "lead" were given
by the project lead on 2026-12-06 (see "Decisions of the lead" below); the rest are defaults the
lead may change.

| Question | Answer |
|---|---|
| Which backend plan? | Spark. No Functions, no Storage, no TTL (lead). |
| How big may images be? | Moments 200 KB (204,800 bytes, as in spec 034 FR-005), proof 300 KB (lead). |
| How is a claim approved without Functions? | A client batch checked by security rules; the approver is an admin and not the claimant; a claimant can withdraw (lead). |
| Who sees the award card? | The winner's friends only; the group page panel stays for members (lead). |
| How many admins and members? | At least 2 admins before the first claim, at most 5; at most 150 members (lead). |
| Where do reels come from? | Spec 035 library and `REELS_BASE_URL`; nothing bundled; report if CORS blocks the web (lead). The web build leaves the in-app mp4 files out, see `pubspec.yaml`. |
| What is "mobile web"? | Only the collapse below 900 px (lead). |
| Can friends write messages? | No message box; three private reactions "Cháy quá", "Cổ vũ", "Giỏi" (lead). They are the `fire`, `cheer`, `great` kinds of spec 034, readable by the poster and the reacting viewer only. |
| When does Dizzy show on return? | Away under 1 / 1 to 5 / over 5 minutes gives surprised / annoyed / angry after a 20 second grace period; all values in one configuration (lead). |
| Is the "3/4 buổi tuần này" line kept? | No (lead). |
| What does the Focus panel promise? | Only what the web does (FR-026) (lead). |
| Which age gate, report and block? | Those of ADR-0019, with screens shown to the lead before they are final (lead). |
| What do the stats mean? | Definitions of FR-015; "Chưa đủ dữ liệu" below 3 sessions (lead). |
| Does the web theme sync between devices? | No. It is stored on the device and follows the OS until chosen (default). |
| Which browsers? | Current Chrome, Edge, Firefox and Safari on desktop (default); checked in Chrome only so far. |
| Does the friend feed keep the phone's limits (30 friends, 10 photos a day, closing card)? | Yes (lead, phase 1 review): one page of the 20 newest moments within 24 hours, closing card, no auto-fill; FR-044 says so. |

## Assumptions

- Desktop first; below 900 px the layout collapses simply, reusing the same cards (no new visual
  style).
- Away notification time and the price list are proposals kept in one configuration; the away
  levels and the grace period are fixed by the lead (FR-025).
- The Focus panel timeline of the boards (2, 5, 8, 12, 20 minutes) is not built; the panel text is
  rewritten (FR-026).
- The "3/4 buổi tuần này" line of the Plan board is removed.
- Pearls, goals and habits reuse the phone rules (ADR-0018 and earlier specs).
- The phone friend feature (spec 034, ADR-0019) is reused, not forked: same consent, report, block,
  reactions private to the sender.
- The Firebase project stays on the Spark plan (ADR-0013, ADR-0019): images are compressed JPEG in
  Firestore, the feed is paginated and cached to stay under the 50k reads per day quota. Remaining
  risk (no TTL: a proof photo nobody opens stays stored until cleaned) is recorded in a new ADR.
- Reels reuse the bounded player and clip metadata (ADR-0003, ADR-0020); nothing is bundled.
- Mobile web is only the simple collapse below 900 px.
- Out of scope: browser extension, overlay on other tabs or apps, chat, public profiles or counts,
  any model training, real-money purchases, Android or iOS work, importing or verifying grades.
- Before public launch the group must read the personal data protection law (Law 91/2025/QH15,
  Decree 356/2025/ND-CP); users may be under 18.

## Decisions of the lead (2026-12-06)

1. Spark plan; JPEG in Firestore: moments 200 KB, proof 300 KB; feed one page of 20, client cache,
   no live listeners.
2. No Cloud Functions; approval is a client batch under rules (`get()` on the member record);
   claimants can withdraw; pending proofs are cleaned when an admin opens the queue; the no-TTL
   risk goes into an ADR.
3. Award card: friends of the winner only; the group page panel stays for members.
4. At least 2 admins before the first claim, at most 5; at most 150 members.
5. and 7. Reels: reuse spec 035 and `REELS_BASE_URL`, rule-based by motivation reason, nothing
   bundled; check the host's cross-origin rules and report.
6. Mobile web: only the simple collapse below 900 px.
7. No message box in the feed; three private reactions.
8. Away levels from the boards (1 and 5 minutes) with a 20 second grace period.
9. Age gate, report and block reuse ADR-0019; screens are shown to the lead.
10. Deploy is not allowed; phase 7 stops after `flutter build web`.
11. The frontend-design skill is missing; the design rules of the prompt (section 2) apply.
