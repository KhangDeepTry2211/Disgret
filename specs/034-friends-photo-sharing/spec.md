# Feature Specification: Friends — Locket-style study photo sharing

**Feature Branch**: `feature/034-friends-photo-sharing`

**Created**: 2026-12-01

**Status**: Approved (project lead, 2026-12-01)

**Input**: "Bạn bè: chia sẻ ảnh học tập kiểu Locket" (phase 7). Boards `Social`, `Camera`,
`SendPhoto`, `Feed`, `Profile`, `MilestoneDone`. Users: signed-in high-school and university
students aged 13 or older. Scenario S3 (keeping it up over days).

**Evaluation criterion**: TODO: nhóm bổ sung tiêu chí đánh giá S3 cho chia sẻ ảnh

## Lead decisions (2026-12-01)

1. Constitution moves to 3.0.0 with ADR-0019: accepted friends only; only the "13 or older" flag is
   stored; a separate share name, typed at consent.
2. Expired photos are deleted online; the poster keeps a copy on their phone only.
3. No count on photos; only the poster sees who reacted.
4. Any photo from the gallery may be used.
5. Labels come only from a just-finished session or a just-achieved milestone; the "Đang học"
   switch is not built.
6. Streak, pearls and weeks joined are visible only to their owner.
7. No pearl for being reacted to.
8. Milestone with photo stays 20 pearls; friend confirmation is 30, weekly cap 40 (ADR-0018
   amendment 1).
9. A reminder about transcripts, student cards and documents before sending; no blocking, no image
   recognition.
10. Photos are stored in Cloud Firestore, no Cloud Storage; the project stays on the free plan.
11. Capture opens the phone's camera app. An in-app camera screen (option B, board `Camera`) is a
    later direction.
12. Label window 60 minutes after a session of at least 5 focused minutes; no suitable session or
    milestone means no posting; the milestone label shows the category only; at most 10 photos a
    day; caption up to 80 characters; a confirmation request closes after 7 days.
13. Expired photos staying online while the poster does not open the app is an accepted, documented
    limitation (also in README).
14. Photo details and image are stored as two documents; at most 30 friends (planning).

## User Scenarios & Testing

### User Story 1 - Turn friend sharing on (Priority: P1)

A signed-in student opens "Bạn bè" for the first time, reads who will see their photos, how long
they are kept and how to delete them, confirms being 13 or older, and chooses a share name and a
username.

**Acceptance Scenarios**:

1. **Given** no signed-in account, **Then** there is no "Bạn bè" tab and its addresses lead to Hôm
   nay.
2. **Given** the first visit, **Then** nothing is sent online before the student agrees.
3. **Given** the student answers that they are under 13, **Then** the feature stays closed, nothing
   is saved and the rest of the app works as before.
4. **Given** a taken or invalid username, **Then** the reason is shown and another can be chosen.
5. **Then** the share name field starts empty; the phone-only display name is not copied.

### User Story 2 - Friends (Priority: P1)

**Acceptance Scenarios**:

1. **Given** an exact username or invite code, **When** a request is sent, **Then** they are not
   friends until the other person accepts.
2. **Given** a pending request, **Then** it can be accepted or declined by the receiver and
   cancelled by the sender; neither sees the other's photos meanwhile.
3. **Given** a partial or unknown name, **Then** nothing is suggested and "không tìm thấy" is shown.
4. **When** a friend is removed, **Then** neither can read the other's photos or profile.
5. **When** a person is blocked, **Then** both stop seeing each other, requests between them are
   refused, and the blocker can unblock (friendship does not return by itself).

### User Story 3 - Take and send a photo (Priority: P1)

**Acceptance Scenarios**:

1. **Given** a session that ended recently, **Then** the label reads for example "Vừa học 45 phút",
   from the saved focused time, and cannot be edited.
2. **Given** a milestone achieved today, **Then** a milestone label can be chosen instead.
3. **Given** neither, **Then** posting is unavailable and the screen says how to get a label.
4. **When** a photo is taken or picked, **Then** what is sent is at most 200 KB, has a long side of
   at most 1080 px, is upright and carries no EXIF or location data.
5. **Given** camera access is refused, **Then** picking from the gallery still works.
6. **Then** the student may add a caption of up to 80 characters, choose all friends or some, sees
   the document reminder and that the photo leaves feeds after 24 hours, and sends.
7. **Given** no network or a full quota, **Then** it says the photo was not sent and keeps it on
   screen to retry.

### User Story 4 - Feed and reactions (Priority: P1)

**Acceptance Scenarios**:

1. **Then** only photos friends addressed to this student, posted in the last 24 hours, newest
   first, are shown.
2. **Given** more than 20, **Then** only the 20 newest are shown.
3. **Then** the feed ends with "Hôm nay bạn bè đăng N ảnh"; above the limit it reads "hơn 20 ảnh".
   Nothing loads after the card.
4. **When** a reaction is chosen, **Then** it can be changed or removed, the poster sees who sent
   which, and no number is shown to anyone.
5. **Given** a photo older than 24 hours, **Then** it is not shown, even if still stored.

### User Story 5 - My profile and my photos (Priority: P2)

**Acceptance Scenarios**:

1. **Then** the owner sees share name, username, the Gret being worn, "Khoảnh khắc" (their photos),
   "Cột mốc", and their own streak, pearls and weeks since they turned friend sharing on.
2. **Then** a friend sees only share name, username, Gret and the milestones the owner chose; none
   by default.
3. **When** any own photo is deleted, expired or not, **Then** it is gone online and from this
   phone.
4. **Given** an expired own photo, **When** the owner opens the app, **Then** it is deleted online
   and kept on this phone.

### User Story 6 - Report and block (Priority: P1)

**Acceptance Scenarios**:

1. **When** a photo is reported, **Then** it disappears for the reporter at once and a report with a
   reason is saved for the team.
2. **When** a person is reported, **Then** all their content is hidden from the reporter at once.
3. **Then** reporting offers blocking; the reported person is not told.

### User Story 7 - A friend confirms a milestone (Priority: P2)

**Acceptance Scenarios**:

1. **Given** an achieved milestone, **When** the owner picks one friend, **Then** that friend sees
   its title, category and date, never the private proof photo, and can confirm or decline.
2. **When** confirmed and the owner opens the app, **Then** the milestone earns 30 instead of 10 or
   20, within 40 pearls per week, once.
3. **Given** a declined, cancelled or 7-day-old request, **Then** nothing changes and another can be
   sent.
4. **Then** after achieving a milestone, "Khoe với bạn bè" and "Giữ riêng tư" are offered; nothing
   is sent without pressing send.

### Edge Cases

- Offline: the tab says it needs a connection; no other tab is affected.
- Sign-in expired: the tab asks to sign in again. Being refused one friend's content (unfriended or
  blocked meanwhile) must not be treated as an expired sign-in.
- Sign-out: local photo copies, hidden-report list and cached photos are removed.
- Account deletion: shared data is removed first; if that fails, the account is not deleted and the
  student can retry.
- A friend deletes their account: they disappear from lists and feeds without an error.
- Two people send each other a request: the second one accepts the first.
- Device clock wrong: expiry follows server time for access.
- Web: a photo is picked from the computer; if capture is not possible, no capture button is shown.
- Student with no friends: the feed explains how to add one; no strangers are offered.

## Requirements

- **FR-001**: Friend sharing MUST exist only for signed-in users who agreed on the consent screen;
  guests and builds without accounts see no trace of it.
- **FR-002**: The consent screen MUST state recipients, retention (24 hours in feeds; online
  deletion happens when the poster next opens the app) and deletion, and ask the 13-or-older
  confirmation; only that flag and the time are saved.
- **FR-003**: Friendship MUST require acceptance by both sides; adding works only by exact username
  or invite code. Remove, block, unblock and report MUST be available. Report and block MUST be
  offered wherever another person's content appears, including friend requests and milestone
  confirmation requests.
- **FR-003a**: A student has at most 30 friends; sending or accepting beyond that is refused with
  the reason.
- **FR-004**: There MUST be no suggested people, public search, public profile, like, reaction,
  friend or follower count, ranking or comment.
- **FR-005**: Sent images MUST be JPEG, at most 204,800 bytes, long side at most 1080 px, with no
  EXIF or location data.
- **FR-006**: The label MUST be produced by the app from a session that ended within the last 60
  minutes with at least 5 focused minutes ("Vừa học N phút"), or a milestone achieved today
  ("Vừa đạt một cột mốc" with its category). It contains no text typed by the student.
- **FR-007**: A photo MUST be readable only by its owner and by chosen recipients who are accepted
  friends, not blocked either way, before expiry; only the owner may change or delete it. These
  limits MUST be enforced by server rules, including the image size limit.
- **FR-008**: The feed MUST show at most 20 photos of the last 24 hours and end with the closing
  card. A student can send at most 10 photos per day.
- **FR-009**: Each viewer has at most one reaction per photo; only the owner and that viewer can
  read it.
- **FR-010**: Expiry MUST NOT depend on a server timer: the app filters, and the owner's app deletes
  expired photos on opening, keeping a local copy.
- **FR-011**: Users MUST be able to delete any own photo at any time, and account deletion MUST
  remove their shared data as listed in ADR-0019.
- **FR-012**: A report MUST hide the content from the reporter immediately and be stored for manual
  review.
- **FR-013**: Friend confirmation and its reward MUST follow ADR-0018 amendment 1, computed from
  saved records.
- **FR-014**: The camera is used only when the student chooses to take a photo, through the phone's
  camera app, so the app asks for no camera permission; if the camera is unavailable or refused,
  gallery picking still works.
- **FR-015**: Existing private sync, its rules and its data MUST keep working unchanged.
- **FR-016**: Rules for pairing, expiry, feed limit, labels, blocking, reports and rewards MUST be
  pure functions with unit tests; image preparation and the server rules MUST have tests.
- **FR-017**: Vietnamese text in `app_strings.dart`; shared widgets; light and dark; controls
  labelled; state not shown by colour alone; reduced motion respected.

## Key Entities

- **Share profile**: how friends see a student (share name, username, invite code, Gret outfit).
- **Friendship / block**: the relation between two accounts.
- **Photo**: image, label, caption, recipients, posting and expiry time.
- **Reaction**: one viewer's cheer on one photo.
- **Chosen milestone** and **confirmation request**: what a friend may see and confirm.
- **Report**: a manual review item.
- **Local photo copy**: the owner's expired photos, on the phone only.

## Success Criteria

- **SC-001**: With two test accounts: add, accept, post after a real session, view, react, report,
  block and confirm a milestone all work.
- **SC-002**: Every sent image in tests is within 204,800 bytes and has no EXIF or location.
- **SC-003**: Rules tests show that a stranger, a pending request, a non-recipient, a blocked person
  and an expired photo are all refused, and that private sync data stays private.
- **SC-004**: A feed never holds more than 20 photos and always ends with the closing card.
- **SC-005**: A first-time user can go from the consent screen to a sent friend request in under 2
  minutes.
- **SC-006**: Reference pictures of the new screens in light and dark.

## Assumptions

- The milestone label shows the category, not the title, because the title is typed text; a title is
  shown to friends only for milestones the owner chose to publish or asks them to confirm.
- No boards exist for consent, adding friends, requests, blocked list, report sheet, friend profile
  or confirmation; they reuse the existing components and are shown to the lead as pictures.
- No notifications about friends' activity; requests and photos are seen when the tab is opened.

## Known limitation: phone clock ahead

The owner's app decides expiry with the phone clock. A phone set more than 24 hours ahead deletes
the student's own unexpired photos online when the app opens (a copy stays on the phone).

## Known limitation

Expired photos are deleted online only when the poster next opens the app while signed in. Until
then they remain stored in Cloud Firestore: friends cannot read them, the poster and the project
team can.

- The 10-photos-a-day limit counts the photos still kept (online or on this phone), so deleting a
  photo frees a place that day. This is accepted.

## Legal note

Before anyone outside the project team uses this feature, the group must read the current personal
data protection law (Law 91/2025/QH15, Decree 356/2025/ND-CP, in force 2026-01-01; see
`design/redesign-2026-11/HANDOFF.md`). This is not legal advice.

## Out of scope

Home-screen or lock-screen widget showing friends' photos and an in-app camera screen (both
possible later directions), video, chat, comments, group albums, push notifications, content
recognition.
