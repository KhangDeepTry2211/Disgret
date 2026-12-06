# ADR-0018: Pearls for term goals and real-life milestones, computed from saved records

- Status: Accepted (project lead, 2026-11-30, "as proposed"; photos allowed)
- Date: 2026-11-30
- Amends: ADR-0009 (pearls come from study sessions only)
- Related: spec 033, ADR-0017 (Diji)

## Context

ADR-0009 computes the pearl balance from saved sessions and never stores it, so it cannot drift or
be counted twice, and nothing is taken away. Term goals and milestones add a second source. Grades
and milestones are self-reported, so the source must be capped.

## Decision

`balance = max(0, session pearls + reward pearls − spent)`.

Reward pearls are a pure function of the saved term and milestone records. No amount, balance or
"claimed" flag is stored, and there is no claim button: a reward counts as soon as the fact is
saved.

### What earns

| Fact in a saved record | Pearls |
|---|---|
| Subject's final score reaches its target | 30 |
| Otherwise, final score at most 0.5 below the target | 15 |
| At least 80% of the subject's study plan done, whatever the score (adds to the above) | 10 |
| Plan checkpoint "học đều" done (80% of its planned study days) | 5 |
| Plan checkpoint midterm score entered | 10 |
| Plan checkpoint project or assignment marked done | 10 |
| Milestone confirmed by the student | 10 |
| Milestone confirmed with a photo | 20 |

The final exam checkpoint carries no pearls of its own: its reward is the goal reward.

A target lowered at midterm (once per subject) counts in full: the final score is compared with the
target in force.

### Caps

- Per term: at most **150** pearls from that term (goals and checkpoints).
- Per calendar week (Monday to Sunday, by the date a milestone was achieved): at most **40** pearls
  from milestones.
- Capped records are ordered by date, then id; what exceeds a cap earns nothing. The screens show
  what was actually earned.

### Never twice, never taken back

- Each fact belongs to one record id and one rule, so recomputing gives the same total.
- A milestone can be marked achieved only **3 days** or more after it was created.
- An achieved milestone, an entered final score and a finished term cannot be edited or deleted,
  except by "Xoá toàn bộ dữ liệu" or sign-out. Unachieved milestones and unfinished subjects can.
- The record keeps the fact that a photo was attached when the milestone was achieved; deleting the
  photo later removes the file and keeps the reward.
- Only one term can be open at a time, and terms may not overlap, so the term cap cannot be
  multiplied.

### Conditions added while implementing (stricter than proposed)

Without them a student could create short or past terms one after another and collect the term
cap again and again.

- A term lasts at least **8 weeks**, ends today or later, and starts after every earlier term ends.
- The midterm and final dates are at least 3 days after the term was created.
- A midterm score can be entered from the midterm date, a final score from the final date; a
  project can be marked done from 3 days after the term was created.
- A subject or term that already earned pearls cannot be deleted.

### Storage and privacy

- New boxes `terms` and `milestones` and `milestone_photos`; nothing is
  synced, so nothing is added to ADR-0013's list.
- Sign-out removes them like the other study data, because another account must not read the
  grades. Since they are not on the account, they cannot be restored; the sign-out dialog must say
  so.
- No name, student number or transcript is asked for.

## Alternatives

- Store a reward ledger: simpler to cap, but it is the stored balance ADR-0009 rejected.
- A weekly cap over all rewards: end-of-term results arrive together and would mostly be lost.

## Consequences

- A student can claim false grades; the term cap bounds it at about 30 hours of study.
- Clearing data or signing out lowers the balance, as deleting sessions already can; the balance
  never shows below 0 and bought items stay.

## Amendment 1: milestones confirmed by a friend (Accepted)

- Date: 2026-12-01
- Accepted by the project lead on 2026-12-01, as drafted.
- Related: ADR-0019, spec 034.

### What earns

| Fact in a saved record | Pearls |
|---|---|
| Milestone confirmed by the student | 10 |
| Milestone confirmed with a photo | 20 |
| Milestone confirmed by a friend | 30 |

The levels do not add up: a milestone earns the value of its **highest** level (30 at most, with or
without a photo).

### Rules

- A student can ask only for an achieved milestone, so the 3-day wait still applies.
- The request goes to one accepted friend. At most one request per milestone is open at a time; it
  closes after 7 days, or when the friend declines, either side ends the friendship or blocks, or
  the student cancels it. Another request may follow.
- When the app reads a confirmation, it saves the confirmation date on the milestone record on the
  phone. This is the only change allowed to an achieved milestone, happens once and is never
  removed. Rewards are still computed from the records; nothing else is stored.
- The weekly cap stays **40** pearls from milestones, counted by the week the milestone was
  achieved, whenever the confirmation arrives. Capped records keep the order date, then id. A
  confirmation can move which record receives the capped pearls but never lowers the week's total.
- A confirmation that was saved stays after unfriending, blocking or account deletion by the
  friend.
- The confirming friend earns nothing.

### Limits

- Milestones are not synced (ADR-0018), so sign-out or clearing data removes the confirmation with
  the milestone.
- If the student does not open the app before the friend's account or the request is deleted, the
  confirmation is lost.
- Two accounts of one person can confirm each other; the weekly cap bounds this to 40 per week.
