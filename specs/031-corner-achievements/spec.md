# Feature Specification: Gret corner and achievements in the new design

**Feature Branch**: `feature/031-corner-achievements`

**Created**: 2026-11-30

**Status**: Approved

**Input**: "Góc của Gret và thành tựu theo giao diện mới" (phase 4 of the Nov 2026 redesign).
Boards: `Shop`, `ShopOutfits`, `ShopScenes`, `BuySheet`, `Wardrobe`, `Achievements2` in
`design/redesign-2026-11/`. Scenario: S3 (keeping it up over several days), criterion R of spec 004.

Replaces the layout of spec 004 (FR-005) and spec 014; their rules stay.

## Lead decisions (2026-11-30)

1. Two screens: "Gret của tôi" and "Cửa hàng"; the shop tabs keep their names Linh vật, Tủ đồ, Biển.
2. The catalog stays as it is (items, prices, unlock rules). The boards decide only the look.
3. Outfits stay Gret-only.
4. Achievements is restyled only and stays parked (ADR-0004).

## User Scenarios & Testing

### User Story 1 - Dress Gret in "Gret của tôi" (Priority: P1)

From Hôm nay the student opens "Gret của tôi": a large picture of their companion in the chosen
sea, three rows (Nhân vật, Trang sức, Cảnh quan) saying what is in use, and "Vào cửa hàng".
The Trang sức row opens the wardrobe, where an owned item is put on or taken off.

**Independent Test**: With an owned item, open the wardrobe, tap it, see it on Gret and in the row;
tap it again and it comes off.

**Acceptance Scenarios**:

1. **Given** saved choices from an earlier version, **When** the screen opens, **Then** the same
   mascot, sea and worn items are shown.
2. **Given** an owned head item is worn, **When** another head item is put on, **Then** only the new
   one is worn.
3. **Given** no owned item, **When** the wardrobe opens, **Then** it says so and offers the shop.
4. **Given** a friend instead of Gret, **Then** the wardrobe says outfits show on Gret only.

### User Story 2 - Buy in the shop (Priority: P1)

The shop has the pearl balance and three tabs. Tapping something not yet usable opens a sheet. With
enough pearls it shows what will be left and "Mua"; with too few it shows how many are missing and
buying is disabled.

**Independent Test**: With 25 pearls buy "Nơ hồng" (20): 5 remain and it is worn. Open "Áo phao"
(120): the sheet says 115 are missing and nothing can be spent.

**Acceptance Scenarios**:

1. **Given** a balance at least the price, **When** "Mua" is tapped, **Then** the item is owned and
   in use, and the balance drops by the price.
2. **Given** a balance below the price, **Then** the missing number is shown and "Mua" is disabled.
3. **Given** two quick taps on "Mua", **Then** the price is paid once.
4. **Given** pearls spent exceed pearls earned (sessions deleted), **Then** the balance shows 0.
5. **Given** an item opened by a streak, by studying or sold later, **Then** the sheet says what is
   needed and offers no purchase.
6. **Given** the Tủ đồ tab, **When** an outfit is tapped, **Then** the preview tries it on Gret
   without owning it.
7. **Given** the Biển tab, **Then** it holds the eight seas, the six home decorations and the two
   café looks.

### User Story 3 - Achievements in the new look (Priority: P2)

The achievements screen shows a blue summary card (levels reached out of nine, progress to the next
level) and one row per level with a progress ring, the count and whether it is reached.

**Independent Test**: With 12 completions, level 1 reads reached (10/10), level 2 reads 12/30.

**Acceptance Scenarios**:

1. **Given** 0 completions, **Then** 0/9 and every level says it is not reached.
2. **Given** 1000 or more, **Then** 9/9 and the card says the highest level is reached.
3. **Then** there are no categories, no claim buttons and no pearl rewards.

### Edge Cases

- Unknown stored ids are ignored; nothing is migrated or deleted.
- Small phones and large text: no overflow; the sheets scroll.
- Animations removed: previews are still and sheets appear at once.
- Web: both screens work; no native calls.

## Requirements

- **FR-001**: Pearl earning, balance and unlock rules MUST NOT change; the Economy board is not
  applied.
- **FR-002**: `/gret-corner` MUST show "Gret của tôi" (preview with arrows to browse seas, balance,
  three rows, "Vào cửa hàng"); the shop MUST be its own route with the tabs Linh vật, Tủ đồ, Biển,
  opening on Tủ đồ unless a row asks for another tab.
- **FR-003**: From Hôm nay an affordable outfit MUST be bought and worn in at most 4 taps.
- **FR-004**: Cards MUST say their state in words (Đang dùng/Đang mặc/Đang đặt, Đã có, price,
  streak or study progress, Sắp có), never by colour alone.
- **FR-005**: The buy sheet MUST have an enough and a short state (User Story 2).
- **FR-006**: At most one outfit per position is worn; drawings and ids are those of spec 030.
- **FR-007**: Achievements MUST keep the nine levels of `achievements.dart` and stay unreachable.
- **FR-008**: Screens MUST use the shared widgets of spec 026/027, theme tokens only and Vietnamese
  text from `app_strings.dart`, in light and dark mode.
- **FR-009**: No camera button, real money, Diji, semester goals or social feature.

## Success Criteria

- **SC-001**: 100% of earlier saved choices appear unchanged and the balance is the same.
- **SC-002**: The balance is never negative in any tested path.
- **SC-003**: Reference pictures exist for every new screen state in light and dark.

## Assumptions

- Day and night follow the clock (spec 030); "Biển đêm" is not an item.
- The pearl icon changes on these screens only.
