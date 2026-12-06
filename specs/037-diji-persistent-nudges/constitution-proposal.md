# Constitution proposal for spec 037 (not applied)

The project lead approves amendments (Governance). This is a proposal only; the constitution is
**not edited** by this branch until the lead says so. Current version: 3.0.0.

## Proposed amendment: version 3.1.0 (MINOR, materially expands Principle I)

Add one bullet to Principle I, after the bullet on infinite-feed mechanics:

> - Diji's notifications are bounded: a notification offers at most one clip (ADR-0003, ADR-0015,
>   ADR-0022); the number sent is capped per session and per day and each cap is a named constant;
>   the student can mute the day, quiet hours always win, and Diji stops by itself after the
>   student has been away for three days. A notification has no streak-loss threat, no comparison
>   with other people and no "snooze" that restarts it. Nothing about nudges leaves the phone
>   (Principle II).

Add one sentence to Principle II, in the "no tracking" bullet:

> - Measurements of how the student reacted to Diji (returned, turned it off) stay on the device,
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
