# DisGret redesign handoff (Nov 2026)

Source of truth for the new UI/UX. Produced in a Claude design canvas (skills used: impeccable, emil-design-eng; the "taste" skill was not available there). These are **design previews, not Flutter code**. UI text stays Vietnamese; code and docs in English.

Live canvas: https://claude.ai/artifact/6Q5R4iSvNLtNbsPNdWHzFK (may be edited by the designer; this folder is a snapshot of 2026-11-29).

## What is in this folder

Everything is already extracted next to this file (`screens/`, `mascots/`); the zips are backups and can be deleted. Prompts for Claude Code are in `PROMPTS.md`. Decide with the team whether `screens/` should be committed to git (about 12 MB).

| Path | Use |
|---|---|
| `screens.zip` -> `screens/<Board>.png` | Rendered screen (390x844 phone boards, larger "sheet" boards for rules/specs). **Look at these first.** `-Dark` = dark mode. |
| `boards-html.zip` | Exact HTML/CSS of every board + `canvas.json` (board titles and positions). Read it for exact spacing, radii, shadows. Do not ship it. |
| `tokens.json` | Light/dark color and glass tokens. |
| `mascots.zip` -> `mascots/*.svg` + `meta.json` | Gret (5 states), 8 friend species, Diji (4 states), 8 accessories with price and slot. Use with `flutter_svg`. |

Sheets that carry rules, not screens: `Economy` (pearl economy), `Mascots`, `Social`, `Diji`, `DijiTrain`, `Scenario`, `Logo`, `Environments`. Read their PNGs before the related feature.

## Conflicts with the existing app (decide before coding)

1. **Gradients.** `CONTEXT_DisGret.md` says "no decorative gradients". The redesign deliberately uses a subtle gradient on primary buttons (`g1`->`g2` in tokens) and glassmorphism. The redesign supersedes the old rule. Keep widget names (`GradientPillButton`) as they are.
2. **Font.** App ships Be Vietnam Pro; the design uses **Nunito** 600/700/800. Nunito supports Vietnamese. Bundle it in `assets/fonts/` (the app must work offline). Switch via `app_theme.dart` only.
3. **Colors.** Light bg is `#E9F1FA` (was `#F4F7FB`), dark bg `#06090F` (same). Dark primary button is `#1A6BCB` with gradient `#2272D4`->`#164FA8`. Map tokens into `AppColors`; screens must not hard-code colors.
4. **Glass.** Surfaces use blur 18 + saturate 160%. `BackdropFilter` is costly on the weak emulator and on web; limit to nav bar, cards on top of blobs and sheets, and provide a solid fallback.
5. **Navigation.** Old app: Trang chủ, Reels, Focus, Thói quen. New design: **Hôm nay, Thói quen, Tiến độ** (+ proposed 4th **Bạn bè**). Reels is no longer a tab: it is reached from Diji, the Focus "distracted" flow and Reset break. Keep ADR-0003 (bounded motivation: one clip, then back to study).
6. **Mascot.** Gret is a whale (the round version in `mascots/gret-*.svg`). Do not redraw it.

## Design system

- Radii: buttons pill (999), cards 24-28, sheets 32 top. Cards are glass: `surface` color + border `line` + `shadow`.
- Buttons: primary = gradient + inset top highlight; glass = `surface` + border; icon buttons 44px circle. Min touch target 44.
- Pearl icon: small white pearl, stroke `#6F9AD3` (needs contrast on light cards).
- Motion (Emil rules): press = `scale(0.97)` 160ms `cubic-bezier(0.23,1,0.32,1)`; sheets 320ms `cubic-bezier(0.32,0.72,0,1)`; only animate transform and opacity; never animate from scale(0) (start 0.95 + opacity); no animation for things used 100+ times a day; respect `MediaQuery.disableAnimations`.
- Accessibility: all controls labelled in Vietnamese, contrast checked in both modes, state never conveyed by color alone.

## Screen map (board -> feature)

| Board(s) | Feature | Backing today |
|---|---|---|
| Main/Dark, FocusSetup, FocusRun, FocusDone, ResetBreak | Home, Focus, Reset break | exists, restyle |
| Habits, CreateHabit, Report, Achievements, Settings | Habit tracker, progress, settings | exists (H1-H3), restyle |
| Splash, Skeleton | Loading | new, local only |
| Login, Register | Auth | Firebase sync (S1/S2), restyle |
| Reels, ReelsDone | One-clip motivation | exists, simplify to full-bleed + swipe down + single "Vào học thôi" button |
| Shop*, BuySheet, Wardrobe, Achievements2, Economy | Characters, accessories, scenes, pearls | new, local Hive |
| Milestones, CreateMilestone, MilestoneDone | Real-life milestones | new, local Hive |
| Camera, SendPhoto, Feed, Profile | Locket-style social | **needs backend**, UI only for now |
| DijiNotif, DijiSheet, DijiPick, DijiBack, DijiSettings | Diji nudges when distracted | new, builds on Focus "left app >= 3s" detection and Reset break |
| DijiGoals, DijiPlan, DijiMid, DijiEnd | Semester goals | new, local Hive |

## Rules decided in the design (keep them)

- Pearls are earned by **behavior**, never by time spent in the app; only added, never deducted; purchases use earned pearls only (no real money in v1); purchases are permanent. Economy numbers on the `Economy` board are proposals, not balanced.
- Semester goals: 3 reward tiers (reach goal / within 0.5 / completed >= 80% of the plan regardless of grade). Grades are self-reported; cap pearls per term; never ask for student ID or name in photos.
- Diji: max 3 nudges per Focus session, quiet hours, default threshold 5 minutes, only knows the app name, never content. Nudge 1 = gentle, nudge 2 = exactly one clip chosen by the user's motivation reason, then stop. Never push study at night; suggest rest.
- Social: friends only, no public counts, bounded daily feed, photos expire from the feed after 24h, activity label generated from a real Focus session (not editable).
- Diji v1 is **rule-based + structured context**. An LLM can later phrase messages; it must not receive app names or content. No model training is part of the course project (see `DijiTrain`).

## Suggested order (one spec per phase, see CLAUDE.md Spec Kit flow)

1. Design system: tokens, Nunito, glass/primary/icon buttons, nav bar, cards, motion helpers. Golden tests for light/dark.
2. Restyle existing screens: Home, Focus, Reset break (Flutter side; Kotlin screen colors in `colors.xml`), Habits, Report, Settings, Login/Register, Splash, Skeleton.
3. Mascot widgets from SVG + environments; Reels simplification.
4. Pearls + shop + wardrobe + achievements (Hive; migration for existing data).
5. Diji local nudges (local notifications, Focus integration) and Diji settings.
6. Semester goals and real-life milestones.
7. Social: only after Firebase sync (S1/S2) exists; needs rules, moderation, age gate. Not part of the current course deliverable unless the group decides so.

## Constraints and open questions

- Photos in the design are placeholders; no real photos or third-party artwork are included.
- Under-18 users: data protection law changed (Decree 356/2025 replaced 13/2023 on 2026-01-01). The group must read the new text before collecting student data. Not legal advice.
- iOS cannot detect the foreground app like Android; Diji and Reset break are Android-first.
- Open: pearl balance numbers, reward caps per term, whether "Bạn bè" becomes a 4th tab, Gret vs old cyan Gret (the designer chose the round whale).
