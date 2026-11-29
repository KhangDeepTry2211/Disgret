# Research: Restyle Existing Screens (027)

## R1 Gret SVG states

- Copy `gret-{happy,cheer,calm-headphones,sleep,away}.svg` to `assets/mascots/gret/` (bundled,
  offline). `GretSvg(mood:)` maps `MascotMood`: happy, neutral → happy; celebrating, proud, love,
  wink → cheer; focused → calm-headphones; sleeping → sleep; sad, surprised → away.
- Gentle bob (4.2 s inOut, 4 px) only when animations are allowed (board `.bob`).
- Alternative rejected: redrawing Gret with CustomPainter (HANDOFF: do not redraw).

## R2 Night band

- One `NightBand` widget paints the Main/Login header: sky #0A2A6B (`AppColors.navyDeep`), stars,
  moon, dashed arc, two waves (#123F8F / #0C3278, white crest line). Colours are added to
  `AppColors` (night palette) and are the same in both modes, as on the boards (Dark board uses
  the same band, with a darker sky).
- Waves drift only with animations allowed (board `.driftA/.driftB`, 7–9 s inOut).

## R3 Today stats

- `TodayFocus.from(sessions, today)`: minutes = Σ focusedSeconds ÷ 60 (floor) of sessions that
  started today; distractions = Σ distractionCount. Pure, unit-tested. Exposed by
  `todayFocusProvider`, which re-reads the session repository whenever habit logs, today or the
  focus session state change (sessions are written when a session ends).

## R4 14-week heat map

- Habit cards use `HabitHeatCalendar(weeks: 14)` coloured with `AppColors.heatOf`; the 14-week rate
  is `HabitScience.completionRate(history, today − 13 weeks, today)`; streak =
  `HabitScience.currentStreak`. "Tổng thể" passes 14 instead of 20.

## R5 Skeletons

- Real waits: `focusStatsProvider` (FutureProvider) on Tiến độ → Phiên học, and the installed-app
  list on Ứng dụng bị chặn. Both swap the spinner for `Skeleton` blocks shaped like the content.
- Hôm nay has no wait (Hive is opened before `runApp`), so its skeleton board is not used.

## R6 Kotlin colours

- `colors.xml` keys keep their names; values move to the dark tokens (bg #06090F, surface
  rgba(20,34,56,.55) → solid #0E1726, text #E8F1FF, muted #A9B8D0, primary #1A6BCB, accent
  #4CC9F0). The emulator keeps the old APK's resources until reinstalled: uninstall first.
