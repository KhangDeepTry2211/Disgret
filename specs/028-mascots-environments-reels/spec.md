# Feature Specification: Mascots, Environments and Simple Reels ("Linh vật, cảnh quan và Reels đơn giản")

**Feature Branch**: `feature/028-mascots-reels` (from `feature/027-restyle-screens`)

**Created**: 2026-11-30

**Status**: Draft

**Input**: Project lead: "GIAI ĐOẠN 3: linh vật, cảnh quan và Reels đơn giản." Boards:
`Mascots`, `Environments`, `Reels`, `ReelsDone`, `Main`, `FocusRun` (+ dark) in
`design/redesign-2026-11/screens/`; SVGs in `design/redesign-2026-11/mascots/`.

**Scenario served**: S1 (hard to start: a short, finite dose of motivation with one obvious way
into studying, criterion R2.2), S2 (distracted: exactly one reel, one button back, a calm Gret on
the intervention screen) and S3 (keeping it up: friendly mascots and a sky that follows the day).

## Lead decisions (2026-11-30)

- D1 Swiping **down** moves to the next reel inside the same bounded dose (at most 3 before a
  session). No swiping back, no looping, no automatic move to another reel. ADR-0003 is amended by
  a new ADR and the constitution wording follows (version 2.1.0).
- D2 The reel screen has exactly one button, "Vào học thôi". Before a session it starts the planned
  session (replacing "Bỏ qua" and the end-card start buttons); after a distraction it returns to
  the running session. Leaving without studying is the system / browser Back. The clip title stays;
  the "1/3" label, tags, progress bar, close button and end card are removed.
- D3 After the last reel of a before-session dose, the ReelsDone screen offers "Bắt đầu 5 phút" and
  "Để sau" (board), replacing spec 001 FR-007's end-card actions.
- D4 After a distraction, the single reel stays on its last frame with the same button; ReelsDone
  is never shown.
- D5 The new mascots replace the old Gret on restyled screens, the guided tour and the Kotlin
  Reset Break screen. The Focus scene (sea and café) keeps the layered mascots with species and
  outfits. Old mascot and accessory assets stay in the repository.
- D6 The Hôm nay band shows the **day sea** by day and the **night sea** in dark mode or at night
  (18:00–05:59, the app's existing sea clock).
- D7 Café and misty forest are built as widgets only (no pearls, no shop); the existing Quán San Hô
  stays as it is.
- D8 The existing way into Reels from Focus (the "Xem reel / Học tiếp" sheet after a distraction)
  is kept and restyled; no new card on the Focus screen.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One dose, one way into studying (Priority: P1)

A student about to study watches up to three short clips, swipes down for the next one, and at any
moment presses "Vào học thôi" to start.

**Independent Test**: from Hôm nay hold to start; the reel fills the screen with only its title and
the button; swipe down moves on at most twice; after the third the ReelsDone screen appears.

**Acceptance Scenarios**:

1. **Given** the motivation step before a session, **Then** the clip fills the screen, with no top
   bar, no position, no tags, no like/save/share, no "next clip" wording, only the title and "Vào
   học thôi".
2. **Given** a clip that is not the last, **When** the student swipes down, **Then** the next clip
   plays; swiping up does nothing; a tap still pauses and resumes.
3. **Given** a clip that is not the last ends, **Then** it stays on its last frame (no loop, no
   automatic next).
4. **Given** the last clip ends, or the student swipes down on it, **Then** ReelsDone shows how many
   clips were watched, with "Bắt đầu 5 phút" and "Để sau"; no gesture brings a clip back.
5. **Given** any clip, **When** "Vào học thôi" is pressed, **Then** the planned session starts.
6. **Given** a screen reader, **Then** a labelled action moves to the next clip while one exists.

### User Story 2 - One reel back to study after a distraction (Priority: P1)

1. **Given** a running session and "Xem reel" on the distraction sheet (or "Xem 1 reel động lực" on
   the intervention screen), **Then** exactly one reel plays (the pinned one when it exists);
   swiping does nothing; "Vào học thôi" returns to the session; Back does the same.
2. **Given** the distraction sheet, **Then** it uses the new look with "Xem reel" and "Học tiếp"
   (and the break suggestion as before).

### User Story 3 - The new mascots (Priority: P2)

1. **Given** Hôm nay, the launch screen, summary, achievements, sign-in/up and the guided tour,
   **Then** the round Gret appears in the state that matches the moment, read aloud in Vietnamese.
2. **Given** the eight friend species, **Then** each can be drawn by one widget with a Vietnamese
   screen-reader label.
3. **Given** a blocked app during a session, **Then** the native screen shows the round Gret
   (distracted state) breathing inside the countdown ring.

### User Story 4 - Environments (Priority: P3)

1. **Given** Hôm nay by day in light mode, **Then** the band is the day sea; **given** dark mode or
   night, **Then** the night sea; text and buttons stay readable on both.
2. **Given** the four environments (day sea, night sea, café, misty forest), **Then** each is drawn
   without bitmap images, moves only its background layer with a loop of at most 6 seconds, and
   stands still when animations are removed.

### Edge Cases

- No reel matches: the step is skipped as before.
- A clip fails to load: it shows its title and the button; swiping down moves on; on the last clip
  ReelsDone shows (before a session).
- Fewer than three eligible reels: ReelsDone shows the real count (singular wording for 1).
- The app goes to the background: playback pauses, the watch record is kept once.
- Web: videos without blur background as before; the swipe works with the mouse.

## Requirements *(mandatory)*

- **FR-001**: `GretView(state)` draws five states (happy, calm with headphones, sleep, cheer,
  away) from the bundled SVGs, and `FriendView(species)` draws the eight friends (octopus, crab,
  jellyfish, penguin, pufferfish, seahorse, starfish, turtle); each exposes a Vietnamese
  semantics label. Nothing is redrawn or accessorised.
- **FR-002**: Environments are painted by code; motion only on background layers, ≤ 6 s per loop,
  none with animations removed.
- **FR-003**: A before-session dose holds at most 3 reels, a distraction dose exactly 1; the
  recommendation rules and the pinned after-distraction reel are unchanged.
- **FR-004**: Reels move forward only, by a downward swipe, within the dose; never loop or advance
  alone between clips.
- **FR-005**: One button "Vào học thôi" on the reel screen; ReelsDone with "Bắt đầu 5 phút"
  (small step) and "Để sau" (back to Hôm nay) before a session only.
- **FR-006**: Records stay as in spec 002: a watch record per reel shown, `startedFocus` when a
  session starts from it; a `motivation_skipped` record when "Vào học thôi" is pressed before the
  current clip has finished (it replaces "Bỏ qua").
- **FR-007**: During a session the clock stays paused while the step is open (unchanged).
- **FR-008**: All new text is Vietnamese from `app_strings.dart`; no like, comment, share, save or
  count element exists.
- **FR-009**: Out of scope: shop, pearls, Diji, accessories, deleting old assets, changing the
  Focus scene.

### Key Entities

No stored data changes.

## Success Criteria *(mandatory)*

- **SC-001**: At most 3 reels per opening before a session and 1 after a distraction can ever be
  seen, whatever the gestures.
- **SC-002**: A session starts or resumes in one tap from every reel screen.
- **SC-003**: Every mascot drawn has a Vietnamese screen-reader label.
- **SC-004**: 0 bitmap images are used for the environments.
- **SC-005**: All existing recommendation tests pass unchanged.

## Assumptions

- The ReelsDone screen uses the cheering Gret over the night sea, without the board's pearl.
- The board's quote-card look is a placeholder; real clips remain full-bleed video.
- Sign-in/up and the launch screen keep their current backgrounds (boards show them at night).
