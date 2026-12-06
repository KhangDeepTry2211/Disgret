# Constitution proposal for spec 037 (applied as 3.1.0 on 2026-12-06)

The project lead approved this amendment on 2026-12-06 and it is applied in
`.specify/memory/constitution.md` (version 3.0.0 to 3.1.0) on this branch, in its own commit.

## Amendment: version 3.1.0 (MINOR, materially expands Principle I)

Add one bullet to Principle I, after the bullet on infinite-feed mechanics:

> - Dizzy's notifications are bounded: a notification offers at most one clip (ADR-0003, ADR-0015,
>   ADR-0022); the number sent is capped per session and per day and each cap is a named constant;
>   the student can mute the day, quiet hours always win, and Dizzy stops by itself after the
>   student has been away for three days. A notification has no streak-loss threat, no comparison
>   with other people and no "snooze" that restarts it. Nothing about nudges leaves the phone
>   (Principle II).

Add one sentence to Principle II, in the "no tracking" bullet:

> - Measurements of how the student reacted to Dizzy (returned, turned it off) stay on the device,
>   are never synced or exported, and are cleared with the local data.

## Why

Principle I forbids engagement mechanics, and a persistent, daily reminder is the part of this
product closest to one. Writing the limits into the constitution makes them binding for later
changes, not only for this feature. If the lead prefers to keep the constitution as it is, the
limits stay in ADR-0021 and ADR-0022 only.

## Not needed

- Principle II (permissions): no new Android permission; `POST_NOTIFICATIONS` already exists.
- Principle II (age): the Persistent tone is never chosen from an age; no age is stored.
- Principle IV: no new package and no backend call.
