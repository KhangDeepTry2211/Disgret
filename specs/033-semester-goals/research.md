# Research (033)

## R1 Reuse

| Existing | Use |
|---|---|
| `Goal`, `Habit` | unchanged; a subject may point at a habit |
| sessions | plan completion and Diji's remark |
| `Pearls` (ADR-0009) | unchanged; rewards are a second pure source |
| `achievements.dart` | unchanged |
| `DijiView`, tone, quiet hours, settings, `LocalNotifications` | reminders and bubbles |

## R2 Design against code

Friend confirmation, share and post controls hidden (need a server). The transcript-photo note
removed. "Nhận N ngọc trai" becomes "Xong": rewards are computed. Every reached goal is 30 (the
board's 20 for an easy subject dropped, ADR-0018). The "about 4 more hours a week" estimate and
the reverse study schedule are dropped: no data supports them. Earlier reminders before exams
(DijiTrain) are not part of this phase.

## R3 Needed final

`final = w × midterm + (1 − w) × exam`, so `needed = (target − w × mid) / (1 − w)`, rounded up to
0.1. Scores are kept as whole tenths to avoid rounding errors. Other course marks are not
modelled; the screen names the assumption.

## R4 Plan completion

A study day is done when the linked habit's sessions that day reach the planned minutes. For each
week of the window at most the planned days count; part weeks are scaled. Without a linked habit
nothing is measured. "Học đều" uses term start to midterm, the plan bonus term start to final.

## R5 Photos

`image_picker` with width 1280 and quality 80; bytes in a Hive box so web works the same way.
