# ADR-0025: Web social data on Spark

- Status: Accepted (project lead, 2026-12-07, with constitution 3.2.0)
- Date: 2026-12-06
- Amends: ADR-0019 (friend photo sharing: allow-list addition and limitation)
- Related: ADR-0013, ADR-0026, spec 038

## Context

The web version adds friend moments and study groups with achievements. The Firebase project
(`disgret-qs8m`) is on the free Spark plan: no Cloud Functions, no Cloud Storage, no TTL policies.

## Decision

- Images are stored in Firestore as re-encoded bytes without EXIF: moments at most 200 KB, a
  grade-sheet proof at most 300 KB. The feed loads 20 items per page, cached, with no listeners.
- No Cloud Functions. Approving a claim is a client-side batch write that the security rules
  validate: the approver must be an admin of the group and must not be the claimant. A claimant can
  withdraw their own claim.
- Proofs are deleted by the client when an admin opens the queue, and when a claim is decided or
  withdrawn. Groups need at least 2 admins before the first claim, at most 5 admins, at most 150
  members.
- The ADR-0019 allow-list gains: the grade entries of a claim (subject name, credits, grade), the
  redacted proof photo (readable by that group's admins only), and the group documents of
  `specs/038-web-version/data-model.md`.

- Counts (lead, 2026-12-07): a group page shows its member count only. No number of title holders
  and no number of claimants is shown or stored for display.

- As built (phase 6, 2026-12-07): titles live in `titles/{uid}/items` (outside `users/{uid}`, whose
  owner may write anything); the award card is its own `awardCards` collection read by the
  winner's friends; members store their share name; claims unreviewed for 14 days are closed.
  Fields: `specs/038-web-version/data-model.md`.

## Remaining risk

Without TTL a proof nobody cleans stays until an admin opens the queue. If a group has no active
admin the file stays indefinitely. It is readable only by that group's admins. Mitigation: the
withdraw action and cleanup on every queue open; revisit if the project moves to Blaze.

An approved claim (the typed grades, no photo) stays in the group after its owner leaves; the owner
can no longer read it, and account deletion removes it.
