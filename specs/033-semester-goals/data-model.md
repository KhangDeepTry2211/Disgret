# Data model (033)

Scores are integers in tenths (0 to 100).

## Term (box `terms`, key id)

| Field | Type | Rule |
|---|---|---|
| `id` | String | |
| `level` | enum `highSchool`, `university` | unknown reads as `university` |
| `createdAt`, `start`, `end`, `midtermDate`, `finalDate` | date | start ≤ midterm ≤ final ≤ end |
| `subjects` | list of Subject | |

## Subject (inside Term)

| Field | Type | Default |
|---|---|---|
| `id`, `name` | String | |
| `previous`, `target` | tenths | |
| `midWeight` | int percent 10 to 90 | 40 |
| `habitId` | String? | null |
| `daysPerWeek` | int 1 to 7 | 5 |
| `minutesPerDay` | int | 30 |
| `projectDate`, `projectDoneAt` | date? | null |
| `midScore`, `midAt` | tenths?, date? | null |
| `loweredAt` | date? | null (target lowered once) |
| `finalScore`, `finalAt` | tenths?, date? | null |

## Milestone (box `milestones`, key id)

| Field | Type | Default |
|---|---|---|
| `id`, `title` | String | |
| `category` | enum `study`, `health`, `work`, `personal` | `personal` |
| `due`, `createdAt` | date | |
| `wantsPhoto` | bool | false |
| `achievedAt` | date? | null |
| `provedByPhoto` | bool | false (kept after the photo is deleted) |

## Photo (box `milestone_photos`, key milestone id)

JPEG bytes.

Diji settings gain `planReminders` (bool, default true).
