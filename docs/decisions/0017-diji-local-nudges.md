# ADR-0017: Diji, rule-based nudges on the phone

- Status: Accepted (project lead, 2026-11-30)
- Date: 2026-11-30
- Related: ADR-0003/0015 (bounded motivation), ADR-0006 (local notifications), ADR-0008, spec 032

## Context

A student who leaves a session for a long time gets nothing until they come back. The redesign adds
Diji, a guide that nudges a few times and offers one way back.

## Decision

- Rules only, computed on the phone: no model, no service, no network.
- Detection is the focus session's own leave and return. Diji does not read which app is open and
  does not use usage access; the privacy text says exactly that.
- Delivery: an in-app timer shows the notification on time while the process lives; an inexact
  alarm (`flutter_local_notifications`) is set as a fallback. No exact-alarm or other new
  permission.
- At most three per session, quiet hours, a mute for the day, sleep advice at night, one clip.
- Settings stay in the profile box and are not on the ADR-0013 sync list.

## Consequences

- Without the Reset break foreground service Android may freeze the process, and the fallback alarm
  can be some minutes late.
- Study reminders and Diji share one notification plugin; each cancels only its own ids.
