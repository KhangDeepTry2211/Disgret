# Friends reef, phase 3 (profiles) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this
> plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The design's phase 3: both profiles open on a sea band with the person's big mascot,
milestones become highlight circles, and photos sit in a 3:4 grid with the minutes on a pill.

**Architecture:** The shared profile pieces (page, band, header, highlights, grid) move to
`lib/widgets/friends/profile_parts.dart`; `my_profile_screen.dart` and
`friend_profile_screen.dart` use them. No new data: a friend's grid is their photos already in
the feed, and opening one starts the story viewer at it (`?photo=<id>` on the viewer route).

**Tech Stack:** Flutter 3.50, Riverpod 3, go_router, flutter_test goldens (Windows).

**Spec:** `docs/superpowers/specs/2026-12-06-friends-reef-design.md`, phase 3 (the lead asked to
go ahead, 2026-12-06: "đợt 3 luôn").

## Global Constraints

- No counts on people or photos; streak, pearls and weeks stay on my profile only.
- Tokens from `app_theme.dart` (`AppFriends`), strings from `app_strings.dart`, 44 dp targets,
  semantics on every control, light and dark, large text without overflow on 360 × 640.
- No new packages, network calls, Firestore fields or Hive boxes.

## Calls made for the lead (phase 3 was "least settled")

- The Khoảnh khắc / Cột mốc switch on my profile goes: highlights first, then the grid, as on
  Instagram.
- A friend's profile also gets a grid: their photos to me still in the feed (24 hours). A tile
  opens the story viewer at that photo; the big mascot opens it at the first new one, with the
  same sun / pale ring and asleep mascot as the band.
- Highlight circles all look the same (no "shown" colour); whether friends see a milestone is
  the switch in its sheet.
- The grid pill: clock and "25 phút" for a session photo, flag and "Cột mốc" for a milestone one.

## Review Focus

- A friend unfriended while their profile is open: "Không xem được hồ sơ này." as today.
- A friend's photo expiring while its tile is shown: the viewer opens at their first photo, or
  closes if none is left (phase 2's rule).
- Toggling "Cho bạn bè xem" in the sheet updates the sheet itself, not only after closing it.
- Large text: circles' titles wrap to two lines and the row scrolls sideways; no overflow.
- Loading and error states keep the band (back button reachable) without a header.

### Task 1: Profile parts and both screens

**Files:** create `lib/widgets/friends/profile_parts.dart` (`ProfilePage({header, actions,
children})`, `ProfileHeader`, `ProfileSection`, `Highlights`, `MomentGrid`); rewrite the two
profile screens on them; `AppFriends.profileMascot = 112`, `highlight = 64`,
`highlightWidth = 80`, `thumbAspect = 3 / 4`; strings `profileFriendNoMoments(name)`,
`highlightOpen(title)`; router `friendMoments(uid, {photo})`, `FriendMomentsScreen(photoId)`.

- [ ] Tests (`test/friends_reef_test.dart`, group "profiles"): "my profile: band, numbers, then
  highlights and the grid" (no `PillSegments`, `highlight-m1`, tile 3:4, pill `25 phút`);
  "a highlight of mine opens its controls in a sheet" (switch `show-m1` shows it to friends and
  the sheet follows); "a friend's highlight is read only" (title, "Bạn bè đã xác nhận", no
  switch); "a friend's photo opens the viewer at it" (`profile-photo-p2` → `moment-p2`); "the
  big mascot opens their photos, asleep without any" (`profile-mascot`, note
  `profileFriendNoMoments`); "large text fits" (1.5 on 360 × 640, both profiles).
- [ ] Existing flow tests stay green (`moment-mine` sheet, delete, report/block, numbers only
  mine).

### Task 2: Gates

- [ ] `dart format`, `flutter analyze`, full `flutter test --update-goldens`; look at
  `friends_me_*` and `friends_friend_*`; README demo line; design doc phase 3 wording; spec 034
  contract note.
