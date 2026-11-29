# Feature Specification: New Look, Phase 1 — Design System ("Giao diện mới")

**Feature Branch**: `feature/026-design-system`

**Created**: 2026-11-29

**Status**: Draft

**Input**: Project lead: "GIAI ĐOẠN 1: chỉ làm NỀN TẢNG giao diện, chưa làm tính năng mới. Spec:
'Giao diện mới (design system)'." Source of truth: `design/redesign-2026-11/HANDOFF.md`,
`tokens.json` and the boards `Main`, `Dark`, `Habits`, `FocusRun`, `Settings`, `Splash`,
`Skeleton` (and their `-Dark` versions).

**Scenario served**: all three (S1 hard to start, S2 distracted mid-session, S3 keeping it up). A
calmer, clearer, consistent look lowers the effort of the first tap (S1, criterion R2.2 "start
within 10 minutes"), keeps the return-to-study button obvious after a distraction (S2) and makes
the daily check-in pleasant enough to repeat (S3). This phase adds no new screen or flow; it gives
every later phase the same building blocks.

**Decisions taken with the lead (2026-11-29)**:

- The uncommitted "navy modern" look was committed as spec 025 (`75b63d0`); this spec replaces its
  palette and font.
- One font family, Nunito (600/700/800), for headings and text; Plus Jakarta Sans and Baloo 2 are
  dropped.
- The brand colour of the logo, launcher icon, Android splash and the Kotlin Reset Break screen
  stays navy until phase 2.
- The redesign's subtle gradient on primary buttons and its glass surfaces supersede the older
  "no decorative gradients" rule (HANDOFF conflict 1).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The app wears the new palette and font everywhere (Priority: P1)

A student opens the app after updating. Every existing screen now uses the light sky background
(dark: near-black night sea), the new blues and the rounded Nunito type, in both light and dark
mode, with no screen left in the old navy and no text in another font.

**Why this priority**: it is the visible foundation; every shared widget and later phase reads its
colours, type and radii from it.

**Independent Test**: open Hôm nay, Thói quen, Tiến độ and Cài đặt in light and dark mode; colours
match `tokens.json`, all text is Nunito, and the existing tests still pass.

**Acceptance Scenarios**:

1. **Given** light mode, **When** any tab is shown, **Then** the page background is #E9F1FA, body
   text #0B0F17, secondary text #3F506B, primary actions #0B4F9C.
2. **Given** dark mode, **When** any tab is shown, **Then** the page background is #06090F, text
   #E8F1FF, secondary text #A9B8D0, primary actions #1A6BCB, links and selected items #4CC9F0.
3. **Given** the phone is offline on first launch, **When** any screen opens, **Then** Vietnamese
   text with diacritics renders in Nunito (nothing is downloaded).

---

### User Story 2 - Buttons, cards and the tab bar feel the same on every screen (Priority: P1)

Wherever a later phase needs a main action, a secondary action, a round icon action, a card, the
bottom tab bar, a sheet or a loading placeholder, it uses one shared piece that already looks like
the boards and already behaves well (labels, touch size, press feedback, dark mode).

**Why this priority**: phase 2 restyles every screen with these pieces; without them each screen
would re-invent its own.

**Independent Test**: a gallery of the shared pieces rendered in light and dark mode matches the
boards (sizes, radii, colours), and each has a widget test.

**Acceptance Scenarios**:

1. **Given** a primary button, **Then** it is a pill with a subtle blue gradient (light #1A6BCB →
   #0B4F9C, dark #2272D4 → #164FA8), white bold text, a soft glow and a light top highlight; while
   pressed it shrinks to 97 % and its glow tightens.
2. **Given** a glass button or a glass card, **Then** it shows a translucent light surface (dark:
   translucent navy) with a thin bright edge and a soft shadow; cards have 24 corners, buttons are
   pills.
3. **Given** a round icon button, **Then** it is a 44 × 44 circle with a Vietnamese label read by
   TalkBack.
4. **Given** the tab bar, **Then** it floats above the content inset from the edges, holds three
   icon-only tabs (Hôm nay, Thói quen, Tiến độ) whose names TalkBack reads, and the selected tab sits
   in a gradient pill that glides to the tab chosen; the selected tab is also marked as selected
   for screen readers (not by colour alone).
5. **Given** a sheet opened from the bottom, **Then** it has 32 rounded top corners, a drag handle
   and slides up in about a third of a second with a drawer-like ease.
6. **Given** data still loading, **Then** a skeleton of soft rounded blocks shows, with a slow
   shimmer that stops when animations are turned off.

---

### User Story 3 - The glass look never makes the app slow or unreadable (Priority: P2)

On the web preview and on a weak emulator, frosted glass (background blur) can stutter. The
student still sees the same layout and colours, on solid surfaces instead of blurred ones.

**Why this priority**: the team tests on a slow emulator and on Chrome; the app must stay smooth
there, but the phone build keeps the glass.

**Independent Test**: run the gallery with glass turned off; every glass piece renders an opaque
surface of the matching colour and nothing else changes.

**Acceptance Scenarios**:

1. **Given** the web build, **Then** glass pieces use solid surfaces and no background blur.
2. **Given** the Android build started with the "solid glass" switch, **Then** glass pieces use
   solid surfaces.
3. **Given** the default Android build, **Then** the tab bar and glass cards blur what is
   behind them (sheets are opaque on the boards, so they need no blur).

---

### User Story 4 - Motion is quick, purposeful and can be turned off (Priority: P2)

Press feedback is instant, sheets glide in, things appear from 95 % size with a fade (never from
nothing), and with the system's "remove animations" setting on, everything shows its final state at
once.

**Independent Test**: with animations removed, pressing, opening a sheet, a skeleton and the tab
pill all render their end state with no running animation.

**Acceptance Scenarios**:

1. **Given** "remove animations" is on, **When** a sheet opens or a tab changes, **Then** it appears
   in its final place with no transition and the skeleton does not shimmer.
2. **Given** a press on any shared button, **Then** feedback starts within the first frame and lasts
   160 ms.

### Edge Cases

- Very long Vietnamese labels on a button or tab: one line, ellipsis, no overflow on a 320-wide
  screen.
- A disabled primary button: flat, low-contrast face, no glow, not pressable, announced as
  disabled.
- Large system font (1.3×): buttons and cards grow in height rather than clipping text.
- Screens that still use old navy helpers until phase 2 (the navy header bars): they keep compiling
  and pick up the new blues through the same helpers.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: All colours of `tokens.json` (light and dark: background, glass surface, nav surface,
  edge line, outline, text, muted text, primary, primary text, accent, tint, on-blue card, button
  gradient, glow, heat map) are available from the one theme file; screens and shared widgets take
  colours only from there.
- **FR-002**: Nunito is bundled with the app, works offline and is the only text font; headings use
  weight 800, titles and labels 700, body text 600.
- **FR-003**: Corner radii: pills for buttons and chips, 24 for cards, 32 for the top of sheets.
- **FR-004**: Shared pieces exist and are used through one import: primary button (existing name
  `GradientPillButton`), glass button, 44 px round icon button, glass card, floating three-tab bar,
  bottom sheet, skeleton, and motion helpers. `GradientProgressBar` keeps its name.
- **FR-005**: Every glass piece has a solid fallback: on the web always, on Android when a build-time
  switch asks for it; the fallback colour is the glass colour as it looks over the page background.
- **FR-006**: Motion follows HANDOFF: press = scale 0.97 over 160 ms with a strong ease-out; sheets
  320 ms with a drawer ease; entrances from 0.95 scale plus fade; only scale, position and opacity
  animate; nothing animates when the system asks to remove animations.
- **FR-007**: Every control has a Vietnamese label for screen readers, a touch target of at least
  44 × 44, and selected/disabled states not conveyed by colour alone.
- **FR-008**: Text on its background meets WCAG AA (4.5:1 for body text, 3:1 for large text and
  controls) in light and dark mode; checked by tests.
- **FR-009**: Out of scope and unchanged: the Kotlin Reset Break screen, `colors.xml`, the logo,
  the launcher icon, the Android splash, the launch overlay colour, the sea illustrations and the
  mascots; no data, route or flow changes; no new permission.
- **FR-010**: Everything works on the web preview (no native call, no blur).

### Key Entities

None: no data model change.

## Success Criteria *(mandatory)*

- **SC-001**: 100 % of the shared pieces have a light-mode and a dark-mode test.
- **SC-002**: 0 colour literals in the shared pieces and in screens touched by this phase.
- **SC-003**: The app shows all text in Nunito with networking turned off.
- **SC-004**: Every existing test still passes after the switch (no regressions in flows).
- **SC-005**: Every text colour pair used by the shared pieces meets the contrast levels of FR-008.

## Assumptions

- Phase 2 restyles each screen (Hôm nay header, Focus, Habits, Settings, Login, Splash, Skeleton
  placement); this phase only changes theme values and adds pieces, so screens change colour and
  font but not layout.
- The weak-emulator switch is a build-time flag rather than an in-app setting (no new setting UI
  in this phase).
- Exact pixel goldens are compared only on the developer's Windows machine (font rasterising
  differs on the Linux CI); CI runs the property-based widget tests for the same pieces.
- `screens/*.png` and the zips in `design/redesign-2026-11/` are not committed (about 12 MB);
  `HANDOFF.md`, `tokens.json`, `PROMPTS.md` and the mascot SVGs are.
