# UI contract (031)

## Routes

| Route | Screen | Opened from |
|---|---|---|
| `/gret-corner` | Gret của tôi | Hôm nay (button and shortcut), unchanged |
| `/gret-corner/shop?tab=mascots\|wardrobe\|sea` | Cửa hàng (unknown or missing tab: wardrobe) | Gret của tôi |
| none | Thành tích (parked) | nothing |

## Gret của tôi

- Top bar: back, "Gret của tôi", pearl balance.
- Preview: chosen sea and companion; chip with the sea name (and its lock while browsing); arrows
  "Biển trước" / "Biển sau" (browsing to an open sea chooses it).
- Rows (key `corner-row-mascot|outfit|sea`): Nhân vật → shop `mascots`; Trang sức → wardrobe
  sheet; Cảnh quan → shop `sea`.
- Primary: "Vào cửa hàng" → shop `wardrobe`.
- Wardrobe sheet: owned outfits (`wardrobe-item-<id>`), tap toggles wear; "Mua thêm" → shop
  `wardrobe`. Empty: says nothing is owned. Friend chosen: says outfits show on Gret only.

## Cửa hàng

- Top bar: back, "Cửa hàng", pearl balance. Segments: Linh vật, Tủ đồ, Biển.
- Linh vật: two columns, `corner-mascot-<species>`.
- Tủ đồ: try-on preview, position chips, three columns, `corner-item-<id>`, pearl hint.
- Biển: sea cards `corner-sea-<place>`; decorations `corner-decor-<id>`; café segments and preview
  `corner-cafe-preview-<look>`.
- Tap: an open sea not in use is chosen at once; every other card opens the sheet.

## Sheet

| Entry state | Detail | Primary | Secondary |
|---|---|---|---|
| pearls, enough | "Sau khi mua còn lại N" | "Mua · P ngọc trai" (buy and use) | "Để sau" |
| pearls, short | "Còn thiếu N ngọc trai" | "Mua · P ngọc trai", disabled | "Để sau" |
| streak, study, premium | what is needed | none | "Đóng" |
| usable, not in use | | "Mặc" / "Chọn" / "Đặt" | "Đóng" |
| in use, removable | | "Cởi ra" / "Cất đi" | "Đóng" |
| in use, not removable | "Đang dùng" | none | "Đóng" |
