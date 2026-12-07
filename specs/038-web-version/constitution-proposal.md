# Constitution amendment proposal for spec 038 (approved and applied)

**Approved by the lead and applied on 2026-12-07 as constitution 3.2.0** (task 038-T004). Open
question 1: keep only the member count. The text below is kept as the record of the proposal.

Constitution 3.1.0 forbids parts of the approved 038 spec. Nothing is amended until the lead says
yes. Proposed text for version 3.2.0 (MINOR: new rules added to existing principles).

## 1. Platform and Technology Constraints

Replace "Target: Android only (ADR-0001). Web is used only for fast UI iteration; iOS and desktop
are unsupported" with: "Targets: Android (full product) and the web in desktop browsers (study,
planning, statistics, shop, friends and groups; no Reset Break, no blocked-app detection, no
scheduled notifications). iOS and desktop apps are unsupported. A web page cannot see other tabs and
no feature may claim to." ADR-0001 gets a "superseded in part" note; new ADR for the web target.

## 2. Principle I, scenario scope and the social feature

Replace the single allowed social feature with two:

1. Private photo sharing between friends who both accepted (unchanged, ADR-0019).
2. **Study groups with pre-set achievements** (new ADR): a group has no chat, no posting and no
   photo feed; admins pre-set achievements and reward items; members can only claim; a claim is
   decided by an admin who is not the claimant; the only output is a title and an accessory item
   shown on the profile and a card in the winner's friends' feed.

Keep every limit of the friend feature. Add: no ranking, no leaderboard and no comparison between
members; a group page MAY show how many members it has and how many hold a title only if the lead
chooses to keep these counts (open question 1); the free-text box in the feed is not allowed.

## 3. Principle II, privacy

- Allow one more kind of photo to leave the device: a **redacted grade-sheet photo** sent by a
  student to the admins of one group they belong to, only after the student redacted name and
  student number, readable only by those admins, and deleted when the claim is decided or
  withdrawn. It is never shown to friends and never used for anything else.
- Allow the grade entries of a claim (subject name, credits, grade) to leave the device for the
  same readers, and the group data of `data-model.md`.
- The app still asks for no real name, student ID, school, age or location. Grades are
  self-entered; an admin's approval is a visual match, never proof of truth (said on screen).
- Fonts stay bundled; reel clips stay on the static host of ADR-0020 and are never bundled in the
  web build.
- ADR-0019 gets an allow-list addition and the limitation "no TTL: a proof nobody cleans stays
  until an admin opens the queue" (new ADR, task 038-T003).

## 4. Open question for the lead

1. Group counts: keep "128 thành viên" and "107 người đã có danh hiệu", "12 người đã săn được" as
   in the boards, or remove all counts to stay inside "no counts"? Recommendation: keep only the
   member count (needed to see the 150 limit) and remove the title and claimed counts, because
   they invite comparison.

## 5. Conflicts found by the analyze step (nothing applied)

| # | Constitution 3.1.0 says | Spec 038 does | Proposed handling |
|---|---|---|---|
| 1 | Platform: "Android only … web only for fast UI iteration" | A supported web target | Amendment text in section 1; ADR-0026. |
| 2 | Principle I: the only social feature is photo sharing | Groups with achievements | Amendment text in section 2. |
| 3 | Principle I: no rankings, no counts of friends or followers | Group page shows member and title counts (boards) | Section 4, question 1: keep only the member count. |
| 4 | Principle I: the feed has a fixed daily limit, ends with a closing card and never refills | FR-044 loads 20 per page, cached, which reads as "load more" | **Resolved by the lead (phase 1 review): FR-044 now follows the rule.** Original note: Recommendation: keep the rule on the web too: one page of the latest 20 moments of the last 24 hours, the closing card at the end, no further page; change FR-044 to say so. Spec 034 also caps 30 friends and 10 photos a day; the web reuses them. Needs your decision. |
| 5 | Principle II: only photos sent to friends may leave the phone | Grade-sheet proof photo sent to group admins | Amendment text in section 3. |
| 6 | Principle II: grades and groups are not on the allow-list | Grade entries and group data leave the device | Section 3 and ADR-0025. |
| 7 | Principle I: a reaction is shown to the person who posted the photo | FR-043 identical (fire, cheer, great, private) | No conflict. Checked against spec 034 data model and `AppStrings` (`reactionFire` "Cháy quá", `reactionCheer` "Cổ vũ", `reactionGreat` "Giỏi"). |

Version change if approved: 3.1.0 → 3.2.0 (MINOR). Applying it is task 038-T004 and waits for you.
