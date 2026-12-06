# Contract (032)

## Routes

| Route | Screen | Guard |
|---|---|---|
| `/diji/settings` | settings | none |
| `/diji/pick` | one clip and why | running session, else Hôm nay |
| `/diji/back` | return, "Bắt đầu 5 phút" / "Để sau" | running session, else Hôm nay |
| `/motivation?context=distracted&reel=<id>&from=diji` | that clip; "Vào học thôi" opens `/diji/back` | as today |

## Notifications (channel `diji`, ids 7001 to 7003)

| Kind | Actions (id) | Payload |
|---|---|---|
| gentle, last | "Quay lại học" (`diji_study`), "Nghỉ có chủ đích" (`diji_break`) | `diji` |
| clip | "Xem 1 clip" (`diji_clip`), "Quay lại học" (`diji_study`) | `diji` |
| sleep | "Mở DisGret" (`diji_open`) | `diji` |

`diji_study` opens `/diji/back`; `diji_break` starts a 5 minute break; `diji_clip` opens
`/diji/pick`; a plain tap or `diji_open` opens the running session. Without a running session every
one opens Hôm nay.

## Ladder

Nudge n of this absence is due `threshold + (n − 1) × 5 min` after leaving, divided by the session
time scale. Planned only while the session total stays at three or less and the due time is before
the session ends. A due time in quiet hours is dropped and not counted. 01:00 to 05:00: a single
`sleep` message. Otherwise by session number: 1 gentle, 2 clip (gentle when clips are off),
3 last.

## Return

Away ≥ threshold (scaled), Diji active, absence not already reminded: Diji sheet. Otherwise the
behaviour of spec 001/3.3.
