# Contract: navigation and screens

## Tabs (approved 2026-12-01)

- Guest or no accounts: `Hôm nay · Thói quen · Tiến độ`.
- Signed in: the same plus `Bạn bè` (4th). The route branch always exists; the destination is shown
  only when signed in. `/friends*` redirects to Hôm nay otherwise.

| Route | Screen | Tab bar |
|---|---|---|
| `/friends` | consent when not joined, otherwise feed | yes |
| `/friends/me` | my profile (Khoảnh khắc, Cột mốc) | yes (Profile board) |
| `/friends/user/:id` | a friend's profile | yes |
| `/friends-post?milestone=:id` | take or pick, label, caption, recipients, send | no |
| `/friends-manage` | invite code, add, requests, confirmations, friends, blocked | no |

"Bạn" in the avatar row opens my profile (the plus badge on the board is not drawn, as it
would promise posting). Entry to posting: the camera button on the feed; "Khoe khoảnh khắc" on the session
summary; "Khoe với bạn bè" on the milestone screen (with "Giữ riêng tư").

## Screen rules

- Feed: header with add-friend and camera buttons; avatar row; photo cards; three reaction chips
  (label and icon, selected state also marked by a check); closing card. No pagination.
- One primary action per screen. Glass cards, `AppColors`/`AppSpacing`/`AppRadius`, strings in
  `app_strings.dart`, 44 px touch targets, semantic labels, reduced motion respected.
- Posting without a label: explanation and no send button.
- The document reminder is always visible above the send button.
- States for every online screen: loading, offline (retry), sign in again, empty.
- No count is shown on a photo or a person; the owner sees reactions as a list of names.
