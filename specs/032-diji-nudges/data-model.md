# Data model (032)

## DijiSettings (profile box, key `diji_settings`; phone-bound, never synced)

| Field | Type | Default | Rule |
|---|---|---|---|
| `enabled` | bool | true | |
| `thresholdMinutes` | int | 5 | one of 2, 5, 10; other values read as 5 |
| `tone` | enum `DijiTone` gentle, direct | gentle | unknown reads as gentle |
| `suggestClip` | bool | true | |
| `quietStart` | int, minute of day | 1320 | 0 to 1439, else default |
| `quietEnd` | int, minute of day | 420 | 0 to 1439, else default; equal to start means no quiet hours |
| `mutedOn` | String `yyyy-MM-dd` or null | null | muted while it equals today |

In memory only: nudges used per session id; the five-minute milestone.
