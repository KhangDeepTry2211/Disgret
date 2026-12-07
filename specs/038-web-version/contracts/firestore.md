# Contract: Firestore rules for the web social layer (038)

Written before the rules. Each line is a rules test in phase 7 (Firebase emulator, port 8089).

## Moments (`photos`, unchanged from 034)

- A friend who is not blocked reads a photo only before `expiresAt` and only if listed in
  `recipients`. Others never read it.
- The image document is at most 204,800 bytes.
- A reaction document is readable by the photo's owner and its author only; the allowed values are
  `fire`, `cheer`, `great` (the three buttons).

## Groups

Paths and fields: `data-model.md`. "Admin" means listed in `groups/{gid}.adminUids`.

| Action | Allowed to | Rule |
|---|---|---|
| Create group | a signed-in student with the sharing consent | creator is the only admin and member, in one batch |
| Read group, members, achievements, awards | members | `exists(members/uid)` |
| Join | a student with the consent | with the link code when joinMode is `link`, or with an invite; memberCount + 1 in the same batch, at most 150 |
| Leave | that member | memberCount - 1 in the same batch; at least one admin stays |
| Manage admins | admins | add one member (at most 5) or step down; never remove someone else |
| Invite | admins | invitee has the consent and no block either way |
| Create, edit, delete achievement | admins | |
| Create or resend claim | a member, for themselves | group has >= 2 admins, achievement exists, proof in the same batch |
| Read claim | claimant and admins | |
| Read proof image | admins who are not the claimant | |
| Approve or reject | an admin who is not the claimant | pending only; proof deleted in the same batch |
| Withdraw | the claimant | `pending` to `withdrawn`, proof deleted |
| Create title, award line, award card | the approving admin, in the approval batch | title and item must equal the achievement's |
| Wear or take off | the title's owner | only `worn` changes |
| Read award card | the winner; their friends while unexpired | |

## Tests that must fail closed

1. Cannot read others' moments.
2. Cannot approve one's own claim.
3. Cannot read proof as a non-admin or as the claimant.
4. Cannot create an achievement as a member.
5. Cannot write another user's titles outside the approval batch.

Added 2026-12-07 (FR-066, FR-068): only the owner and accepted friends read `titles/{uid}/items`
and `groupMemberships/{uid}/items`; a copied group name or colour must equal the group's; a
rejection with `uncovered` fails unless the proof is deleted in the same batch. Neither of those
two documents accepts a join or award time (FR-069).
6. Cannot send a claim to a group with fewer than 2 admins.
7. Cannot join beyond 150 members; cannot set more than 5 admins.
8. No image larger than its limit is accepted.

Logs and test output never contain image bytes or grades.
