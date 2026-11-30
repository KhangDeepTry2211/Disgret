# Research (032)

## R1 What is reused

| Existing | Use |
|---|---|
| `FocusSessionTimer.leave/comeBack` (3 s), `onAppHidden/onAppResumed` | the only detection |
| `FocusNudge` to `app.dart` | the return decision point: Diji sheet or the old feedback |
| `_remindedWhileAway` (intervention shown, break ended) | no Diji for that absence |
| `takeBreak`, `finishEarly` | "Nghỉ" and "đi ngủ" |
| `ReelRecommender`, `MotivationDose`, `/motivation?context=distracted` | one clip |
| `NativeBridge` notification permission | permission row |
| `flutter_local_notifications` (spec 009) | notifications with two actions |

## R2 Delivery

Dart timers run while Android keeps the process; the Reset break foreground service guarantees
that. An inexact alarm with the same id is the fallback; when the timer fires first it cancels the
alarm and shows the notification. Exact alarms rejected: new permission.

## R3 One plugin

The plugin is a singleton with one tap callback, so reminders and Diji share
`LocalNotifications`. Reminder ids stay below 1000 and only those are cancelled on replan; Diji
uses 7001 to 7003.

## R4 Design against code

| Board | Decision |
|---|---|
| "Đổi clip khác" | omitted: one clip |
| Pearls for returning | omitted: pearl rules unchanged |
| "Chỉ trong phiên Focus" toggle | a fixed row |
| "Quyền xem app" | replaced by the privacy sentence and the notification permission |
| Clip picture and length inside the notification | text only |
| Diji sleeping in the Focus corner | not in this phase |

## R5 Actions against the sheet

A notification action and the app's resume arrive in no fixed order. The sheet waits
`DijiConfig.actionGrace` and is skipped when an action arrived.

## R6 Drawing

The design SVGs use gradients and carry large metadata. Copies in `assets/mascots/diji/` are flat
(solid indigo, two translucent halo circles, Gret's white highlight arc) without metadata.
