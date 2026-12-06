# Friends reef, phase 1 (the feed) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this
> plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Bạn bè feed as the design's phase 1: a sea band with friends' mascots, full-bleed
4:5 photo cards with the words and reactions on the photo, double tap to cheer, and a closing card
that leads back to Hôm nay.

**Architecture:** UI only, in the pitch. The band and the card read what the feed already loads
(`friendsFeedProvider`, `friendsOverviewProvider`); no new data, box or network call. Seen photos
come with the viewer in phase 2, so in phase 1 every friend with a photo has the "new" ring.

**Tech Stack:** Flutter 3.50, Riverpod 3, go_router, flutter_test goldens (Windows).

**Spec:** `docs/superpowers/specs/2026-12-06-friends-reef-design.md` (approved by the lead,
2026-12-06), on top of spec 034.

## Global Constraints

- No counts on photos or people; reactions seen only by the poster (ADR-0019, spec 034).
- Colours, sizes and radii only from `lib/theme/app_theme.dart`; strings from `app_strings.dart`.
- Touch targets at least 44 dp; screen-reader labels on every control; reduced motion removes
  every burst and wiggle (tests run with "remove animations" on).
- Light and dark; 360 × 640 phone without overflow.

## Review Focus

- A friend who sent no photo but has one in the feed for others: asleep for me (photos are per
  recipient, the feed only holds mine).
- A photo expiring while the screen is open: its owner falls back to asleep with the card gone.
- Large text (1.5×): caption and pills leave the photo, nothing overflows.
- Double tap on a photo already cheered: stays cheered, no second save.
- Blocked or reported friends: never in the band (the overview already leaves them out).

### Task 1: Sea band

**Files:** Create `lib/widgets/friends/reef_band.dart`; modify `friend_widgets.dart`
(`FriendAvatar` gets `asleep` and `ring`), `friends_screen.dart`, `app_theme.dart` (`AppFriends`
band tokens), `app_strings.dart`; test `test/friends_reef_test.dart`.

- [ ] Test "the sea band puts friends with a photo first, awake with a ring; the others sleep":
  friends Minh, Vy, Khoa; a photo from Vy; band names in order `[Bạn, Vy, Minh, Khoa]`;
  semantics `reefMate('Vy', news: true)`, `reefMate('Minh', news: false)`; Minh's
  `CompanionView.mood == MascotMood.sleeping`, Vy's `happy`.
- [ ] Run, see it fail; build `ReefBand` on `blueCard` with the title, the two round buttons
  (`onDark`) and the mascot row; order: photo owners by newest photo, then the rest in overview
  order; tap opens the profile (viewer in phase 2).
- [ ] Run the friends tests; commit with task 2 and 3 at the end of the phase.

### Task 2: Full-bleed card

**Files:** `friends_screen.dart`, `friend_widgets.dart` (`LabelChip` as a sun sticker),
`bubble_burst.dart` (`showAt`, optional colour), `app_theme.dart`, `app_strings.dart`; tests in
`test/friends_reef_test.dart`.

- [ ] Tests: "the poster's name opens their profile"; "double tap cheers once and never takes it
  away" (store has `cheer` after two double taps); "a double tap bursts bubbles, none when
  animations are removed" (`ValueKey('bubble-burst')`); "with large text the caption and the
  reactions go under the photo" (`textScaler` 1.5: caption not inside `photo-frame-<id>`).
- [ ] Run, see them fail; implement: 4:5 frame, bottom scrim with sticker, caption (3 lines) and
  pills on the photo; `AppFriends.overlayMaxTextScale = 1.3` above which caption and pills go
  under; poster pill as a 44 dp button; double tap = cheer + burst at the finger; chosen pill
  wiggles, "Cháy quá" adds warm sparks.

### Task 3: Closing card

- [ ] Test "the closing card leads back to Hôm nay" (`feedBackToStudy` → `TodayScreen`).
- [ ] Add the text button to the end card after photos (not on the no-friends or refused cards).

### Task 4: Gates

- [ ] `dart format`, `flutter analyze`, full `flutter test --update-goldens`; look at the
  changed friends goldens (feed, feed end) light and dark; README demo script line for the band.
- [ ] Commit on `demo/034-pitch-gret-sea` when the lead asks.
