# Friends reef, phase 2 (the story viewer) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this
> plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The design's phase 2: a full-screen story viewer for a friend's photos, opened from
their awake mascot, and photos counted as seen once shown there, so the band's ring goes pale.

**Architecture:** Seen ids live in the existing `friend_photos` box under a new `viewed:` prefix
(already cleared on sign-out and by "Xoá toàn bộ dữ liệu"; no new box). A `viewedPhotosProvider`
holds them. The reaction logic of the feed card moves to a mixin shared with the viewer. The viewer
is a top-level route (no tab bar) that reads the feed already loaded.

**Tech Stack:** Flutter 3.50, Riverpod 3, go_router, Hive, flutter_test goldens (Windows).

**Spec:** `docs/superpowers/specs/2026-12-06-friends-reef-design.md`, phase 2 (approved by the
lead, 2026-12-06).

## Global Constraints

- No counts; nothing about seeing is sent online; reactions seen only by the poster.
- Tokens from `app_theme.dart`, strings from `app_strings.dart`, 44 dp targets, semantics on every
  control, reduced motion: no fade between photos.
- `/friends*` already redirects guests to Hôm nay; the new path starts with `/friends`.

## Review Focus

- The photo on screen expires: the viewer moves on (or closes) instead of showing a gap.
- Opening the viewer for a friend whose photos are all seen starts at their first photo.
- Sign-out, then sign-in as someone else: no seen ids carried over.
- A single tap must not cheer; a double tap must not move to the next photo.
- Back (system) and the close button leave the band where it was.

### Task 1: Seen photos and the band's rings

**Files:** `lib/data/repositories/friend_photo_repository.dart` (`viewed`, `markViewed`,
`pruneViewed`), `lib/providers/friends_providers.dart` (`viewedPhotosProvider`),
`lib/widgets/friends/reef_band.dart`, `lib/l10n/app_strings.dart` (`reefMoments`, `reefAsleep`
replace `reefMate`), `docs/architecture/data-model.md`; tests in `test/friends_reef_test.dart`.

- [ ] Tests: "a photo shown in the viewer stays seen until it expires" (repository: `viewed(now)`
  has the id, not after `expiresAt`); "seen photos turn the ring pale and come after new ones"
  (order `[Bạn, new, seen, asleep]`, `reef-ring-<uid>` only on new, semantics
  `reefMoments(name, news: false)`); "an awake friend opens the viewer, a sleeping one the profile".
- [ ] Implement; ring colours: new `AppFriends.newRing`, seen `AppFriends.plainRing`, asleep none.

### Task 2: Shared reactions

**Files:** create `lib/widgets/friends/photo_reactions.dart` (`PhotoReacting` mixin: `reaction`,
`react(kind)`, `cheerAt(Offset?)`, `reactionPills({required bool onPhoto})`; `ReactionPill`;
`PhotoWords` for the sticker, caption and pills over the scrim); `friends_screen.dart` uses them.

- [ ] Existing card tests stay green (pure move).

### Task 3: Story viewer

**Files:** create `lib/screens/friends/friend_moments_screen.dart`; `lib/router/app_router.dart`
(`friendsMoments` = `/friends-moments/:uid`, `friendMoments(uid)`); `app_theme.dart`
(`AppFriends.storyBar`, `storyBarGap`, `storyPrevious = 1/3`); `app_strings.dart`
(`momentsPrevious`, `momentsNext`); tests in `test/friends_reef_test.dart`; goldens in
`test/goldens/friends_golden_test.dart` (`friends_moments_<brightness>`).

- [ ] Tests: "the viewer starts at the first new photo, oldest first" (two photos, the older
  seen → the newer shows, bars: one done); "tap right for the next, left for the previous";
  "after a friend's last photo it moves to the next friend with new photos, then closes";
  "close and a swipe down close it"; "a double tap cheers and stays on the photo"; "screen readers
  get Ảnh trước, Ảnh sau and Đóng".
- [ ] Implement: photos of the owner from `friendsFeedProvider` (not expired), oldest first;
  start index = first not in `viewedPhotosProvider` (else 0); mark shown photo seen after the
  frame; left third = previous, the rest = next; queue of next owners = band order with new
  photos; `AnimatedSwitcher` fade of `AppMotion.of(context, AppMotion.fast)` keyed by photo id.

### Task 4: Gates

- [ ] `dart format`, `flutter analyze`, full `flutter test --update-goldens`, look at the viewer
  and band goldens light and dark; README demo line; design doc wording (route, tap zones).
