// 5.4 Cửa hàng (spec 038 FR-014, T035): how the shop of the web describes the existing catalogue.
// What can be bought, at what price and under which rule is `GretCornerCatalog` and the pearl rules
// of ADR-0009 and ADR-0018, shared with the phone; this file only holds the web wording and the
// state of one entry. The Dizzy colours of the board have no drawing yet and are listed as "Sắp có".
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../data/mascot_species.dart';
import '../../providers/gret_corner_providers.dart';
import '../dizzy/dizzy_expression.dart';

/// What an entry shows on its button.
enum ShopState {
  /// Chosen or worn now.
  inUse,

  /// Owned or free, not chosen: "Dùng".
  usable,

  /// Costs pearls, and the student has enough.
  canBuy,

  /// Costs pearls the student does not have yet.
  tooExpensive,

  /// Opens by itself when the streak is long enough.
  lockedStreak,

  /// Not available in this version.
  lockedOther,
}

abstract final class WebShop {
  static ShopState stateOf({
    required CornerLock lock,
    required Unlock unlock,
    required bool inUse,
    required int balance,
  }) {
    if (lock == CornerLock.none) return inUse ? ShopState.inUse : ShopState.usable;
    return switch (lock) {
      CornerLock.pearls => balance >= unlock.price ? ShopState.canBuy : ShopState.tooExpensive,
      CornerLock.streak => ShopState.lockedStreak,
      _ => ShopState.lockedOther,
    };
  }

  /// Pearls still missing for [unlock]; 0 when there are enough.
  static int missing(Unlock unlock, int balance) =>
      balance >= unlock.price ? 0 : unlock.price - balance;

  /// The web wording of a sea and the colours of its preview.
  static ({String note, List<Color> sky, List<Color> water}) seaLook(SeaPlace place) =>
      switch (place) {
        SeaPlace.home => (
          note: 'Mặc định. Sóng trôi nhẹ, Dizzy nổi lên khi bạn xong thói quen.',
          sky: const [Color(0xFF7DB5FF), Color(0xFFB8DAFF)],
          water: const [Color(0xFF2E78E8), Color(0xFF1349B8)],
        ),
        SeaPlace.coral => (
          note: 'Rạn san hô nhiều màu. Mở khi chuỗi học của bạn đủ dài.',
          sky: const [Color(0xFFFFC9A8), Color(0xFFFFE4CC)],
          water: const [Color(0xFF1FA6A6), Color(0xFF0C6E8A)],
        ),
        SeaPlace.ice => (
          note: 'Biển băng yên tĩnh, hợp phiên học cần tập trung sâu.',
          sky: const [Color(0xFFD7ECFA), Color(0xFFEEF7FD)],
          water: const [Color(0xFF6FB6D9), Color(0xFF3A82AE)],
        ),
        SeaPlace.deep => (
          note: 'Đáy biển sâu, ánh sáng đến từ chiếc đèn của Dizzy.',
          sky: const [Color(0xFF0B1840), Color(0xFF16328F)],
          water: const [Color(0xFF0E2466), Color(0xFF050E33)],
        ),
        SeaPlace.kelp => (
          note: 'Rừng tảo bẹ xanh dịu, dễ chịu cho mắt khi học lâu.',
          sky: const [Color(0xFFB8E3CD), Color(0xFFDDF3E7)],
          water: const [Color(0xFF3F9F7A), Color(0xFF1F6B55)],
        ),
        SeaPlace.volcano => (
          note: 'Núi lửa ngầm ấm áp, ánh đỏ chậm rãi ở xa.',
          sky: const [Color(0xFF3B1F2E), Color(0xFF6B2E2E)],
          water: const [Color(0xFF7A2D2D), Color(0xFF3A1414)],
        ),
        SeaPlace.sunken => (
          note: 'Thành phố chìm với những mái vòm cũ trong làn nước xanh.',
          sky: const [Color(0xFF9CC7D9), Color(0xFFCDE5EE)],
          water: const [Color(0xFF2F7F95), Color(0xFF16495E)],
        ),
        SeaPlace.sunset => (
          note: 'Vịnh hoàng hôn, bầu trời chuyển cam khi bạn học xong.',
          sky: const [Color(0xFFFF9A6B), Color(0xFFFFD28A)],
          water: const [Color(0xFF6A5BD1), Color(0xFF332C85)],
        ),
      };

  /// The Dizzy drawing that matches an outfit of the catalogue, when there is one.
  static DizzyAccessory? accessoryOf(String itemId) => switch (itemId) {
    'headphones' => DizzyAccessory.headphones,
    'goggles' => DizzyAccessory.glasses,
    'pink_bow' => DizzyAccessory.bow,
    'sailor_hat' => DizzyAccessory.cap,
    _ => null,
  };
}
