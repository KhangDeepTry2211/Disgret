# Research (028)

## R1 Mascot widgets

- `GretView(state)`: `GretState { happy, calm, sleep, cheer, away }`; callers map `MascotMood`
  with `GretState.of` (unchanged mapping from spec 027 R1). Labels: "Gret đang vui",
  "Gret đang tập trung, đeo tai nghe", "Gret đang ngủ", "Gret đang reo mừng",
  "Gret đang lo lắng".
- `FriendView(species)`: `FriendSpecies` of the eight bundled files; `FriendSpecies.of` maps a
  `MascotSpecies` (null for gret and whale, which have no friend drawing). Bundled copies drop the
  C2PA metadata block; originals stay in `design/`.

## R2 Environments

- `EnvironmentScene(environment, child)` paints the four boards (270 × 300 frames, scaled to
  cover): gradient sky and flat shapes; one background layer drifts (waves, mist) or rises
  (steam) on a 6 s loop; still with animations removed. No images, no mascot inside the painter.
- The Hôm nay band keeps the Main board geometry and gains a day palette (sky #7CC4FF → #2F6FD0,
  sun instead of moon and stars, waves #1A5CC0 / #0F3F96). Day = light mode and not
  `SeaTime.isNight(now)`.
- Contrast on the day sky: white header text and icons sit on navy glass (55 %), about 5:1; the
  status bar uses dark icons over the day sky.

## R3 Reels

- Pure state: `playing → ended` (clip finished, not last or distracted) → swipe → next `playing`;
  last clip finished or swiped (before a session) → `summary`; any exit → `done`.
- Swipe: vertical drag downward, at least 64 px or 300 px/s at release. Upward drags ignored.
- Incoming clip slides in from the top (240 ms, strong ease-out); none with animations removed.
- Accessibility: custom semantics action "Clip kế tiếp" while a next step exists.
- "Vào học thôi" before a session: `StudyStarter.start(planned)`, watch record with
  `startedFocus`; if the clip had not finished, also `motivation_skipped`.
- ReelsDone "Bắt đầu 5 phút": `smallStepMinutes`, `startedFocus` on the last clip.
- Loading error: message plus the same button (no top bar anywhere; Back still leaves).

## R4 Native Gret

- `gret-away.svg` converted to `res/drawable/gret_away.xml` by a script (paths, ellipses and
  circles as vector paths, same colours and opacity); no redrawing. The fins and tail of spec 019
  are no longer drawn; ring, breathing, entrance and bubbles stay. Old drawables stay in `res/`.
- State "away": the board's "Xao nhãng" moment.
