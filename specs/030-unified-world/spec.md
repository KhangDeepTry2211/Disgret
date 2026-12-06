# Feature Specification: One World — New Mascots and Scenery on Every Screen

**Feature Branch**: `feature/030-unified-world`

**Created**: 2026-11-30

**Status**: Approved (lead, 2026-11-30: research D1–D6 as proposed)

**Input**: User description: "Một thế giới thống nhất: linh vật và cảnh quan mới ở mọi màn"
(redesign phase 3.5). Graphics only: round Gret and flat friends everywhere, scenes in the
Environments board style, outfits on the round Gret, unused old art deleted. No change to pearl
rules, or to the layout of Góc của Gret and Thành tích (phase 4).

## User Scenarios & Testing *(mandatory)*

The change serves S1–S3 by keeping one recognisable companion from the first screen to the
intervention, so the student does not meet two different Grets in one session.

### User Story 1 - One Gret and one family of friends (Priority: P1)

A student sees the round Gret and flat friends of one style wherever a mascot appears: Hôm nay,
the study session, the café, the map, onboarding, the quiz, Góc của Gret.

**Why this priority**: two mascot styles side by side is the most visible inconsistency.

**Independent Test**: visit every screen that shows a mascot; none shows a layered drawing.

**Acceptance Scenarios**:

1. **Given** any screen with a mascot, **When** it opens, **Then** only the new drawings appear.
2. **Given** a student who chose a friend before this change, **When** the app opens, **Then** the
   same friend is shown in the new style, with the same name.

### User Story 2 - Bought and worn things stay (Priority: P1)

A student who bought or wears outfits, seas or decorations finds every one of them, drawn in the
new style, with the same price and the same pearl balance.

**Why this priority**: losing a purchase breaks trust and S3.

**Independent Test**: load saved choices from before the change and compare owned, worn, sea,
mascot, decorations and balance.

**Acceptance Scenarios**:

1. **Given** saved choices with every catalog id, **When** the app reads them, **Then** all are
   recognised and drawn; the balance is unchanged.
2. **Given** a worn outfit in each position, **Then** each is drawn on the round Gret in its place,
   one per position.

### User Story 3 - Seas by day and night in one language (Priority: P2)

Each of the eight seas looks like the Environments board (gradient sky, waves, rounded flat
shapes) by day and by night, and still tells the seas apart.

**Why this priority**: scenery fills most of the study screen.

**Independent Test**: show each sea by day and night, side by side.

**Acceptance Scenarios**:

1. **Given** a chosen sea, **When** the study session opens at 10:00 and at 20:00, **Then** the day
   and night versions of that sea appear.
2. **Given** "remove animations", **Then** nothing moves.

### User Story 4 - Map, café, desk, onboarding and quiz (Priority: P2)

The screens without a design board are redrawn in the same style with the same layout and
features.

**Why this priority**: they would otherwise be the last old-style corners.

**Independent Test**: use each feature (goal islands, fog, landmarks, exploration percentage, sea
choice, café talk, desk work, onboarding, quiz) and compare behaviour with before.

**Acceptance Scenarios**:

1. **Given** a goal with explored habits, **When** the map opens, **Then** islands, fog, landmarks
   and percentages are the same as before, in new drawings.
2. **Given** each screen the team did not receive a board for, **Then** the lead gets light and
   dark screenshots to approve.

### Edge Cases

- A stored id that no longer exists in the catalog is ignored, as today.
- A stored drawing-style choice stays stored; it no longer changes anything (research D3).
- A friend without a board drawing (Bơ the hermit crab, Bự the whale) gets a new drawing in the
  family style.
- Small screens and large text keep the current layouts without overflow.
- On the web the scenes draw the same as on Android.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Every mascot MUST be drawn by the round Gret or a flat friend drawing; no layered
  mascot drawing remains anywhere in the app.
- **FR-002**: All catalog ids (outfits, seas, mascots, decorations), names, prices and unlock rules
  MUST stay unchanged; stored choices and the pearl balance MUST be unaffected.
- **FR-003**: Every catalog outfit MUST be drawable on the round Gret at its position (back, body,
  neck, eyes, head), one per position, following the table approved in research D1.
- **FR-004**: Each of the eight seas MUST have a day and a night look, chosen by the existing sea
  clock, painted by code with no large bitmap.
- **FR-005**: Motion MUST be limited to slow background layers and existing meaningful movements,
  and stop with the system "remove animations" setting.
- **FR-006**: The sea map, café, desk, onboarding and quiz MUST keep their layout and features.
- **FR-007**: Water clarity MUST keep its visible effect (research D5).
- **FR-008**: Art and widgets with no remaining reference MUST be deleted and listed; user data
  MUST NOT be deleted.
- **FR-009**: The layout of Góc của Gret and Thành tích and the pearl earning rules MUST NOT
  change, except where a control loses its meaning (research D3).
- **FR-010**: Outfits MUST follow the table and layer order of research D1: back, Gret, body,
  neck, eyes, head.
- **FR-011**: Moods MUST map to the five Gret states (neutral → happy; focused → calm; sleeping →
  sleep; celebrating, proud, love, wink → cheer; sad, surprised → away); each friend has an awake
  and a sleeping pose; blinking and tail wagging are removed, bobbing and desk props stay;
  screen-reader labels still name the mood.
- **FR-012**: The app icon, splash, web icons and reminder icon MUST use logo C (the ring "D"); the
  drawing-style chooser is removed and the stored choice is kept unread.

### Key Entities

- **Catalog entry** (outfit, sea, mascot, decoration): stable id, name, price or unlock rule; only
  its drawing changes.
- **Saved look**: owned ids, worn outfit per position, chosen sea, mascot, decorations, café look,
  drawing style (kept, unused).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 0 screens show an old-style mascot or sea.
- **SC-002**: 100% of saved choices from the current version show correctly after the update, with
  an unchanged balance.
- **SC-003**: Gret, every friend, every outfit and every sea has a light and a dark reference
  image that the lead can review.
- **SC-004**: 100% of new self-drawn art and screens are listed for the lead's approval.

## Assumptions

- Gret states, the eight friend drawings and eight accessories of the design folder are used as
  they are; nothing that exists there is redrawn.
- The study session keeps its scene card (decided in phase 2), although the FocusRun board shows a
  ring only.
- Scene text and buttons sit on glass, as the Environments board requires.
- The native intervention screen already shows the new Gret (spec 028).
