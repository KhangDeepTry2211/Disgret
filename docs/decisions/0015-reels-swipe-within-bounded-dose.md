# ADR-0015: Reels move forward by a downward swipe, inside the bounded dose

- Status: Accepted
- Date: 2026-11-30
- Amends: ADR-0003 (the "no vertical swiping" and end-card parts)

## Context

The November 2026 redesign (spec 028) turns the motivation step into a full-screen clip with a
single button. ADR-0003 forbids vertical swiping and offers "Tiếp" on an end card, which needs a
second button on the clip screen. The risk behind ADR-0003 is the endless, self-feeding scroll and
social pressure, not the gesture itself.

## Decision

- A downward swipe moves to the next clip **only inside the playlist chosen before the step
  opens**: at most 3 before a session, exactly 1 after a distraction. There is no swiping back, no
  loop, no automatic move from one clip to another and nothing is added to the playlist.
- After the last clip, a closing screen ("Đủ liều rồi, vào việc thôi") offers only to start 5
  minutes or leave. No gesture brings a clip back.
- The clip screen has one button, "Vào học thôi" (start the planned session, or return to the
  running one). The position label, tags, progress bar, close button and end card are removed;
  system Back leaves without studying.
- Everything else in ADR-0003 stands: no likes, comments, shares, saves or counts; the
  recommendation rules and the pinned after-distraction reel are unchanged.

## Consequences

- The gesture resembles a feed; the hard limit and the closing screen keep it a dose. Watch whether
  students notice they can swipe (no wording announces the next clip) and R2.1 in the experiment.
- "Bỏ qua" disappears; the `motivation_skipped` record is now written when "Vào học thôi" is pressed
  before the current clip finished.
- Constitution principle I is reworded (version 2.1.0).
