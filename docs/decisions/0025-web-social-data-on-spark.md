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

- Profile visibility (lead, 2026-12-07): accepted friends read a student's list of groups
  (`groupMemberships/{uid}/items`: group name and colour) and their titles
  (`titles/{uid}/items`: group, title, item, worn). Neither holds a date (lead, 2026-12-07,
  constitution 3.2.1): the join time stays in the group's member list, from which the student's own
  page reads it. Nobody else reads these two: not a group
  mate or admin who is not a friend. Friends never read grades, claims or proof photos. Group
  documents stay closed to friends, so name and colour are copied into the student's own record and
  the rules require them to equal the group's. The screens that put a student in a group say so.
- Redaction (lead, 2026-12-07): the header lines start covered; the claimant sees the covered
  picture full size and confirms every area before it is sent; an admin may reject with
  `uncovered`, which deletes the photo in the same batch.

## Remaining risk

The award card in the friends' feed carries the time it was made, so friends learn when a title was
earned for the 24 hours the card lives. A friend who is also a member of the same group reads the
member list, join times included, as any member does. The copied
group name is not updated for friends until its owner opens the groups or profile page again.
Covering is by hand: the app does not find names in the picture.

Without TTL a proof nobody cleans stays until an admin opens the queue. If a group has no active
admin the file stays indefinitely. It is readable only by that group's admins. Mitigation: the
withdraw action and cleanup on every queue open; revisit if the project moves to Blaze.

An approved claim (the typed grades, no photo) stays in the group after its owner leaves; the owner
can no longer read it, and account deletion removes it.
