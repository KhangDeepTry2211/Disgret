# ADR-0016: One drawing style for mascots, scenery and brand

- Status: Accepted (project lead, 2026-11-30)
- Date: 2026-11-30
- Changes: spec 020 (three drawing styles, blink, tail wag), spec 008/025 brand art

## Context

After redesign phases 1–3 the app showed two Grets (round, and layered with three selectable
styles), old-style seas and an app icon with a third Gret.

## Decision

- One style: the round Gret and flat friends; scenery in the Environments board language.
- The drawing-style chooser, blinking and tail wagging are removed; ten moods map to five Gret
  states, friends have an awake and a sleeping pose. The stored style value is kept, unread.
- Catalog ids, names, prices, unlock rules and pearl rules do not change.
- App icon, splash, web and reminder icons use logo C, the ring "D" already used in the app.

## Consequences

- Less expression in the mascots; far fewer assets.
- Self-drawn art (hermit crab, whale, two outfits, seven seas, map, café, desk, home) needs the
  lead's approval and can be redrawn without data changes.
