// 5.2 Design system
// MỘT file duy nhất chứa màu, font, bo góc, khoảng cách và icon của DisGret.
// Màn hình chỉ lấy giá trị từ đây hoặc từ Theme.of(context), không viết mã màu cứng.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mascot_species.dart';

/// 5.2 Palette "Sea glass" (spec 026, redesign Nov 2026): the light/dark tokens of
/// design/redesign-2026-11/tokens.json. Primary buttons carry a subtle gradient and surfaces are
/// frosted glass (this supersedes the older "no decorative gradients" rule); rings and progress
/// bars stay solid. Contrast is checked in test/brand_test.dart.
class AppColors {
  AppColors._();

  static const Color white = Color(0xFFFFFFFF);

  /// Header over the full-bleed sea on Hôm nay (feature 003).
  static const Color transparent = Color(0x00000000);

  /// Logo tile, launcher icon and splash background. Stays navy until phase 2 of the redesign
  /// (spec 026 decision), together with colors.xml and the launcher PNGs.
  static const Color brand = Color(0xFF1C2469);

  /// Sun highlight for pearls and celebrations, with the text colour that reads on it.
  static const Color sun = Color(0xFFFFC93C);
  static const Color onSun = Color(0xFF5C3D00);

  // Night sky over the sea (Main board header): deep and lighter wave. Spec 025 names are kept
  // so screens compile until phase 2 restyles them (research R2).
  static const Color navyDeep = Color(0xFF0A2A6B);
  static const Color navy = Color(0xFF123F8F);
  static const Color navyBright = Color(0xFF1F7AE0);
  static const Color darkHeaderStart = Color(0xFF06122B);
  static const Color darkHeaderEnd = Color(0xFF0C3278);

  /// Primary button gradient (tokens g1 → g2).
  static const Color navyButtonStart = Color(0xFF1A6BCB);
  static const Color navyButtonEnd = Color(0xFF0B4F9C);
  static const Color darkButtonStart = Color(0xFF2272D4);
  static const Color darkButtonEnd = Color(0xFF164FA8);

  /// Text and icons on the night sky and on blue cards (both modes).
  static const Color onNavy = white;
  static const Color onNavySecondary = Color(0xB3FFFFFF);

  /// Translucent fill and edge of round buttons on the night sky (Main board bell button).
  static const Color navyGlass = Color(0x24FFFFFF);
  static const Color navyGlassBorder = Color(0x59FFFFFF);

  /// The glowing trail behind the plane on the Hôm nay header (spec 025).
  static const Color journeyGlow = Color(0xFF8FE0FF);

  /// Success tick.
  static const Color success = Color(0xFF00C17A);

  /// Soft shadows (tokens shadow: light rgba(11,79,156,0.14), dark rgba(0,0,0,0.4)).
  static const Color shadowLight = Color(0x240B4F9C);
  static const Color shadowDark = Color(0x66000000);

  // Dark mode (tokens.dark).
  static const Color darkBackground = Color(0xFF06090F);

  /// Glass surface as it looks over the page: the solid fallback and the Material card colour.
  static const Color darkSurface = Color(0xFF0E1726);
  static const Color darkDivider = Color(0xFF2B3340);
  static const Color darkOutline = Color(0xFF5B7096);
  static const Color darkText = Color(0xFFE8F1FF);
  static const Color darkTextSecondary = Color(0xFFA9B8D0);
  static const Color darkPrimary = Color(0xFF1A6BCB);
  static const Color darkLink = Color(0xFF4CC9F0);
  static const Color darkAccent = Color(0xFF4CC9F0);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkGlass = Color(0x8C142238);
  static const Color darkNav = Color(0xB30E1726);
  static const Color darkNavSolid = Color(0xFF0C131F);
  static const Color darkEdge = Color(0x1FFFFFFF);
  static const Color darkTint = Color(0x294CC9F0);
  static const Color darkBlueCard = Color(0xB8184280);
  static const Color darkBlueCardEdge = Color(0x2EFFFFFF);
  static const Color darkGlow = Color(0x732272D4);
  static const Color darkSky = Color(0xB80F2442);
  static const Color darkBone = Color(0x1AA8C4EB);

  // Light mode (tokens.light).
  static const Color lightBackground = Color(0xFFE9F1FA);
  static const Color lightSurface = Color(0xFFF6F9FD);
  static const Color lightDivider = Color(0xFFCEDEEF);

  /// tokens line2 #7E92B0 darkened to reach 3:1 on the page (lead, 2026-11-29).
  static const Color lightOutline = Color(0xFF7487A6);
  static const Color lightText = Color(0xFF0B0F17);
  static const Color lightTextSecondary = Color(0xFF3F506B);
  static const Color lightPrimary = Color(0xFF0B4F9C);
  static const Color lightLink = Color(0xFF0B4F9C);

  /// tokens accent #1E9BD7 darkened to reach 3:1 on the page (lead, 2026-11-29).
  static const Color lightAccent = Color(0xFF1690D0);
  static const Color lightError = Color(0xFFC62839);
  static const Color lightGlass = Color(0x94FFFFFF);
  static const Color lightNav = Color(0xA8FFFFFF);
  static const Color lightNavSolid = Color(0xFFF8FAFD);
  static const Color lightEdge = Color(0xD9FFFFFF);
  static const Color lightTint = Color(0x1F0B4F9C);
  static const Color lightBlueCard = Color(0xE60B4F9C);
  static const Color lightBlueCardEdge = Color(0x59FFFFFF);
  static const Color lightGlow = Color(0x590B4F9C);
  static const Color lightSky = Color(0xB8DDF1FF);
  static const Color lightBone = Color(0x1A0B4F9C);

  /// Filled containers behind a choice (spec 033 fix): pale on light, deep on dark, so the normal
  /// text colours stay readable on them.
  static const Color lightSelectedContainer = Color(0xFFD3E6FB);
  static const Color darkSelectedContainer = Color(0xFF123A63);
  static const Color lightTertiaryContainer = Color(0xFFD5F0FC);
  static const Color darkTertiaryContainer = Color(0xFF0F3B52);

  /// The page behind glass: one calm wash from pale sea blue to near white, navy to near black in
  /// dark mode (lead's choice after the UI/UX review, 2026-12-06: "Nước nông", in place of the soft
  /// blobs). The top is as light as the outline and the accent allow (3:1).
  static const Color lightPageTop = Color(0xFFE6F1FC);
  static const Color lightPageBottom = Color(0xFFF4F8FC);
  static const Color darkPageTop = Color(0xFF0B1A31);
  static const Color darkPageBottom = Color(0xFF06090F);

  /// Bottom sheets are opaque on the boards (BuySheet, DijiSheet), so they need no blur.
  static const Color lightSheet = white;
  static const Color darkSheet = Color(0xFF0F1B30);

  /// The sheet's drag handle: 40 × 5.
  static const Size sheetHandle = Size(40, 5);

  /// Light top highlight on primary buttons (tokens: inset 0 1px rgba(255,255,255,0.35)).
  static const Color buttonHighlight = Color(0x38FFFFFF);

  /// The light sweep of the skeleton shimmer (both modes).
  static const Color boneShine = Color(0x29FFFFFF);

  // Lịch nhiệt 4 mức (heat0 = ít nhất, heat3 = nhiều nhất), tokens heat.
  static const List<Color> darkHeat = [
    Color(0xFF12233D),
    Color(0xFF163E6E),
    Color(0xFF1F7AE0),
    Color(0xFF4CC9F0),
  ];
  static const List<Color> lightHeat = [
    Color(0xFFE3ECF7),
    Color(0xFFA9C8EA),
    Color(0xFF3D86D1),
    Color(0xFF0B4F9C),
  ];

  static bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  /// The night-sky header gradient (top-left to bottom-right) for the current mode.
  static LinearGradient headerGradientOf(BuildContext context) => _isDark(context)
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [darkHeaderStart, darkHeaderEnd],
        )
      : const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [navyDeep, navy],
        );

  /// The primary button gradient (135°, g1 → g2) for the current mode.
  static LinearGradient buttonGradientOf(BuildContext context) =>
      AppTokens.of(context).buttonGradient;

  /// Soft shadow under floating cards, buttons and the tab bar.
  static List<BoxShadow> softShadowOf(BuildContext context, {double blur = 28, double y = 8}) => [
    BoxShadow(
      color: _isDark(context) ? shadowDark : shadowLight,
      blurRadius: blur,
      offset: Offset(0, y),
    ),
  ];

  /// Lấy 4 màu lịch nhiệt theo chế độ sáng/tối hiện tại.
  static List<Color> heatOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkHeat : lightHeat;

  // Màn Reels: chữ và nút nổi trên video, luôn sáng dù app đang ở chế độ nào.
  static const Color videoBackground = Color(0xFF000000);
  static const Color onVideo = white;
  static const Color onVideoSecondary = Color(0xCCFFFFFF);
  static const Color scrimClear = Color(0x00000000);

  /// 5.7 Guided tour (spec 022): the dimmed, blurred screen around the feature being shown.
  static const Color tourScrim = Color(0x990A2A6B);
  static const Color tourGlow = sun;
  static const Color scrimDark = Color(0xCC000000);
  static const Color scrimTop = Color(0x80000000);

  /// Phủ lên nền mờ của video (đen 45%) để video chính nổi bật.
  static const Color reelBlurScrim = Color(0x73000000);

  /// Lớp mờ đen ở đáy màn Reels để chữ dễ đọc (lớp phủ chức năng, không phải trang trí).
  static const LinearGradient reelScrimGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [scrimClear, scrimDark],
  );

  /// Lớp mờ mỏng ở đỉnh màn Reels để đồng hồ và thanh tiến độ vẫn rõ trên video sáng.
  static const LinearGradient reelTopScrimGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [scrimTop, scrimClear],
  );
}

/// Một màu thẻ thói quen: nền pastel và màu chữ/icon đậm cùng tông để đọc rõ.
typedef HabitColor = ({Color background, Color foreground});

/// 5.2 Bảng 12 màu pastel cho thẻ thói quen, hài hoà với bảng Ocean (xanh biển, ngọc, bạc hà,
/// tím nhạt, hồng, đào, vàng kem...). Dùng chung cho chế độ sáng và tối: nền pastel luôn sáng
/// nên chữ luôn dùng màu đậm đi kèm, không dùng màu chữ của theme.
class AppHabitColors {
  AppHabitColors._();

  static const List<HabitColor> palette = [
    (background: Color(0xFFCFE6FF), foreground: Color(0xFF0B4F9C)), // Xanh trời
    (background: Color(0xFFBFD3F2), foreground: Color(0xFF163E6E)), // Xanh biển
    (background: Color(0xFFC6F1FA), foreground: Color(0xFF0A6680)), // Xanh nước
    (background: Color(0xFFC4EFE9), foreground: Color(0xFF0F6B63)), // Ngọc
    (background: Color(0xFFCFF4DD), foreground: Color(0xFF1E6B45)), // Bạc hà
    (background: Color(0xFFE5F3C4), foreground: Color(0xFF4F6512)), // Chanh non
    (background: Color(0xFFFCEFC0), foreground: Color(0xFF7A5A00)), // Vàng kem
    (background: Color(0xFFFDDCC6), foreground: Color(0xFF94441A)), // Đào
    (background: Color(0xFFFBD5E3), foreground: Color(0xFF9C2F5E)), // Hồng
    (background: Color(0xFFE6DBFB), foreground: Color(0xFF4B3A9E)), // Tím nhạt
    (background: Color(0xFFD7DEFB), foreground: Color(0xFF2F3F9E)), // Xanh oải hương
    (background: Color(0xFFE2E8F0), foreground: Color(0xFF34465F)), // Bạc
  ];

  /// Màu theo vị trí; số ngoài bảng (dữ liệu hỏng) thì quay vòng thay vì báo lỗi.
  static HabitColor of(int index) => palette[index % palette.length];

  /// Màu chấm của lưới Tổng thể theo mức hoàn thành 1–3 (xem HabitScience.heatLevel):
  /// pha nền pastel với màu đậm cùng tông, mức càng cao càng đậm.
  static Color levelColor(int index, int level) {
    const mix = [0.0, 0.2, 0.4, 0.6];
    final color = of(index);
    return Color.lerp(color.background, color.foreground, mix[level.clamp(0, 3)])!;
  }
}

/// 5.2 Khoảng cách.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// 5.2 Bo góc (spec 026): 24 cho thẻ, 32 cho đỉnh sheet, 999 cho nút dạng viên thuốc.
class AppRadius {
  AppRadius._();

  static const double card = 24;
  static const double pill = 999;

  /// 5.3 Frame of the sea scene (hero illustration) on Hôm nay and the onboarding.
  static const double hero = 24;
  static const BorderRadius heroBorder = BorderRadius.all(Radius.circular(hero));

  /// Bottom sheets (spec 026: 32 top corners).
  static const double sheet = 32;
  static const BorderRadius sheetTop = BorderRadius.vertical(top: Radius.circular(sheet));

  static const BorderRadius cardBorder = BorderRadius.all(Radius.circular(card));
  static const BorderRadius pillBorder = BorderRadius.all(Radius.circular(pill));

  /// Text fields (spec 027 boards).
  static const double input = 20;
  static const BorderRadius inputBorder = BorderRadius.all(Radius.circular(input));

  /// Bottom sheet chỉ bo hai góc trên.
  static const BorderRadius sheetBorder = sheetTop;

  /// Ô nhỏ của lịch nhiệt.
  static const double heatCell = 3;
  static const BorderRadius heatCellBorder = BorderRadius.all(Radius.circular(heatCell));

  /// Ô trong lịch tháng, nhãn nhỏ (huy hiệu, nhắc nhở).
  static const double small = 8;
  static const BorderRadius smallBorder = BorderRadius.all(Radius.circular(small));
}

/// 5.2 Kích thước riêng của Habit tracker (4.x).
class AppHabit {
  AppHabit._();

  /// Vòng tiến độ phút trên thẻ thói quen (chạm để tick).
  static const double checkRing = 52;
  static const double checkRingStroke = 5;

  /// Vòng nhỏ của dải 7 ngày.
  static const double dayRing = 36;
  static const double dayRingStroke = 3;

  /// Lịch nhiệt mini 4 tuần trên thẻ.
  static const double miniHeatHeight = 10;
  static const double heatGap = 2;

  /// Ô lớn nhất của lịch nhiệt 16 tuần trong màn chi tiết.
  static const double heatCellMax = 20;

  /// Ô của bảng Tuần.
  static const double weekCell = 28;

  /// Ô icon trên màn chi tiết và nút chọn icon.
  static const double iconTile = 48;

  /// Ô icon nhỏ cạnh tên thói quen trên thẻ.
  static const double smallIconTile = 28;

  /// Thẻ tab "Hôm nay": cỡ emoji/icon và độ dày vạch tiến độ phút.
  static const double todayIcon = 32;
  static const double todayProgress = 4;

  /// Ô tròn T2–CN của tab "Tuần".
  static const double weekCircle = 36;

  /// Chấm lớn nhất của lưới tab "Tổng thể" và số tuần hiển thị.
  static const double overallDotMax = 12;
  static const int overallWeeks = 14;

  /// Spec 027 D2 (Habits board): each habit card shows the last [cardWeeks] weeks, and its
  /// icon tile is [cardIcon] square.
  static const int cardWeeks = 14;
  static const double cardIcon = 44;

  /// Thời gian hiệu ứng khi thẻ được đánh dấu xong và khi thẻ xuất hiện ở mục mới.
  static const Duration cardAnimation = Duration(milliseconds: 320);

  /// Ô tròn chọn màu, chọn số ngày/thứ trong tuần, chọn ngày trong tháng (màn tạo thói quen).
  static const double colorDot = 44;
  static const double dayDot = 40;

  /// Chiều cao nút viên thuốc chọn một trong nhiều lựa chọn (Hằng ngày / Hằng tuần...).
  static const double pillChoice = 44;

  /// Ô ngày trong lịch tháng (Báo cáo, màn chi tiết).
  static const double calendarDay = 36;
  static const double calendarRingStroke = 3;

  /// Biểu đồ cột "Đã hoàn thành" trong màn Báo cáo.
  static const double barChartHeight = 200;

  /// Huy hiệu lục giác của màn Thành tích: trong lưới và trong hộp thoại chúc mừng.
  static const double levelBadge = 72;
  static const double levelBadgeLarge = 104;

  /// Biểu đồ đường điểm sức mạnh.
  static const double chartHeight = 180;

  /// Thời gian chạy hiệu ứng vòng đầy khi tick xong.
  static const Duration tickAnimation = Duration(milliseconds: 450);
}

/// 5.2 Thông số riêng của màn Reels (1.4).
class AppReels {
  AppReels._();

  /// Nền phía sau video là chính video đó được làm mờ. Máy bị giật thì đặt false,
  /// nền sẽ chỉ là màu đen.
  static const bool blurBackground = true;

  /// Độ mờ của nền.
  static const double blurSigma = 30;

  /// Height of the title and the button at the bottom of the page, worst case (two-line title,
  /// system navigation bar). The video is lifted above this block when there is room.
  static const double overlayHeight = 200;

  /// Height of the pill buttons under the video and on the closing screen.
  static const double buttonHeight = 56;
  static const double sideInset = 20;
  static const double topScrim = 120;
  static const double pausedIcon = 96;

  /// A downward drag this long, or this fast, moves to the next reel (ADR-0015); the incoming
  /// reel slides in from the top over [slide].
  static const double swipeDistance = 64;
  static const double swipeVelocity = 300;
  static const Duration slide = Duration(milliseconds: 240);

  /// The closing screen (ReelsDone board, 390 × 844).
  static const double boardWidth = 390;
  static const double boardHeight = 844;
  static const double doneGret = 150;
  static const Color doneBody = Color(0xFFA9B8D0);
  static const Color doneStar = Color(0xB3E8F1FF);
  static const Color doneWave = Color(0xB30B2A5C);
  static const LinearGradient doneSky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0E3A82), AppColors.navyDeep, Color(0xFF050E24)],
    stops: [0, 0.55, 1],
  );
  static const RadialGradient doneGlow = RadialGradient(
    center: Alignment(0, -0.4),
    radius: 0.9,
    colors: [Color(0x594CC9F0), Color(0x004CC9F0)],
  );
}

/// 5.3 The painted environments (spec 028, Environments board, 270 × 300 scenes).
class AppScene {
  AppScene._();

  static const double width = 270;
  static const double height = 300;

  /// A full back-and-forth of the moving layer; the board allows at most 6 s.
  static const Duration loop = Duration(seconds: 6);
  static const double drift = 8;
  static const double steamRise = 5;

  static const LinearGradient daySky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF7CC4FF), Color(0xFF2F6FD0)],
  );
  static const Color sun = Color(0xFFFFF3C2);
  static const Color dayWaveBack = Color(0xFF1A5CC0);
  static const Color dayWaveFront = Color(0xFF0F3F96);

  static const Color nightSkyTop = Color(0xFF0B1E4E);
  static const LinearGradient nightSky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [nightSkyTop, Color(0xFF06122B)],
  );
  static const Color moon = Color(0xFFEAF2FF);
  static const Color star = Color(0xCCFFFFFF);
  static const Color nightWaveBack = Color(0xFF0B2A5C);
  static const Color nightWaveFront = Color(0xFF08224B);
  static const Color glow = Color(0xB34CC9F0);

  static const LinearGradient cafeSky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF7D7A6), Color(0xFFB9733F)],
  );
  static const Color window = Color(0xFFFFE9BF);
  static const Color frame = Color(0xFFB9733F);
  static const Color lamp = Color(0xE6FFF3C2);
  static const Color shade = Color(0xFFE8A44A);
  static const Color wood = Color(0xFF6B3A1E);
  static const Color woodEdge = Color(0xFF8B4E28);
  static const Color cup = AppColors.white;
  static const Color steam = Color(0xAAFFFFFF);

  static const LinearGradient forestSky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFCFEFE6), Color(0xFF5FA98F)],
  );
  static const Color forestSun = Color(0x8CFFFFFF);
  static const Color farTrees = Color(0x8C2F7E68);
  static const Color nearTrees = Color(0xFF1F5E4E);
  static const Color ground = Color(0xFF174A3E);
  static const Color mist = Color(0x14FFFFFF);
}

/// 5.3 Colours of the living sea (feature 003). The water blends from the clear to the murky
/// bands as the sea clarity drops (`SeaScene`). Three bands, top to bottom.
class AppSea {
  AppSea._();

  /// The home sea's sky top, also behind the café windows.
  static const Color skyDay = Color(0xFF7CC4FF);
  static const Color skyNight = Color(0xFF06122B);

  /// Murky water below 70 clarity, top to bottom.
  static const List<Color> murkyDay = [Color(0xFF8FB3A8), Color(0xFF668A7E), Color(0xFF46665C)];
  static const List<Color> murkyNight = [Color(0xFF33514F), Color(0xFF24403F), Color(0xFF17302F)];

  /// How much of the night sky is mixed into shapes at night.
  static const double nightBlend = 0.45;

  /// Where the sea floor starts, as a share of the scene height.
  static const double floorTop = 0.91;

  // Flat shapes shared by the seas (spec 030, Environments board language).
  static const Color fishEye = Color(0xFF0A2A6B);
  static const Color seaweed = Color(0xFF2F9E69);
  static const Color seaweedBack = Color(0xFF4DB37A);
  static const Color bubble = Color(0x99FFFFFF);
  static const Color fish = Color(0xFFFFC94D);
  static const Color fishFin = Color(0xFFFF9F43);
  static const Color litter = Color(0xFFB4B2A9);
  static const Color litterLabel = Color(0xFF9FE1CB);
  static const Color coralPink = Color(0xFFFF8A9E);
  static const Color coralOrange = Color(0xFFFF8A6B);
  static const Color coralPurple = Color(0xFF9B7BF5);
  static const Color sunsetCoral = Color(0xFFFF7A5C);
  static const Color iceberg = Color(0xFFFFFFFF);
  static const Color icebergShade = Color(0xFFCFE8F5);
  static const Color plankton = Color(0xFF9FF5E6);
  static const Color jelly = Color(0xE6C4ADFF);
  static const Color jellyGlow = Color(0x334CC9F0);
  static const Color moon = Color(0xFFEAF2FF);
  static const Color sun = Color(0xFFFFF3C2);
  static const Color sunsetSun = Color(0xFFFFE08A);
  static const Color star = Color(0xCCFFFFFF);
  static const Color crest = Color(0x8CFFFFFF);
  static const Color highlight = Color(0x40FFFFFF);
  static const Color floorShade = Color(0xFF0A2A6B);
  static const Color volcanoRock = Color(0xFF3B3346);
  static const Color lava = Color(0xFFFF8A3D);
  static const Color stone = Color(0xFFEDE3CE);
  static const Color stoneShade = Color(0xFFD9CBB0);
  static const Color moss = Color(0xFF4DB37A);
  static const Color glint = Color(0xFFFFE08A);
  static const Color palmShadow = Color(0xFF4A2E5A);
  static const Color shell = Color(0xFFFFF1E6);
  static const Color kelpGold = Color(0xFFC9A43A);
  static const Color kelpOlive = Color(0xFF8FAF3A);

  /// The colours of each sea by day and by night.
  static SeaLook lookOf(SeaPlace place, {required bool isNight}) {
    return switch ((place, isNight)) {
      (SeaPlace.home, false) => const SeaLook(
        [Color(0xFF7CC4FF), Color(0xFFBFE4FF)],
        [Color(0xFF2F6FD0), Color(0xFF1A5CC0), Color(0xFF0F3F96)],
        Color(0xFFF0D39A),
      ),
      (SeaPlace.home, true) => const SeaLook(
        [Color(0xFF0B1E4E), Color(0xFF16336B)],
        [Color(0xFF0B2A5C), Color(0xFF08224B), Color(0xFF06183A)],
        Color(0xFF3A4570),
      ),
      (SeaPlace.coral, false) => const SeaLook(
        [Color(0xFFFFD3BC), Color(0xFFFFEBDD)],
        [Color(0xFF34C4C0), Color(0xFF1FA3A6), Color(0xFF127C86)],
        Color(0xFFF4D6A6),
      ),
      (SeaPlace.coral, true) => const SeaLook(
        [Color(0xFF1B1440), Color(0xFF33266A)],
        [Color(0xFF145A6B), Color(0xFF0F4757), Color(0xFF0A3442)],
        Color(0xFF4A3F66),
      ),
      (SeaPlace.ice, false) => const SeaLook(
        [Color(0xFFBEE3FA), Color(0xFFEEF8FF)],
        [Color(0xFF7FC8EA), Color(0xFF4FA6D6), Color(0xFF2F7DB4)],
        Color(0xFFE4F3FB),
      ),
      (SeaPlace.ice, true) => const SeaLook(
        [Color(0xFF0A1A3A), Color(0xFF1B3A66)],
        [Color(0xFF1E4A72), Color(0xFF163A5C), Color(0xFF0F2A45)],
        Color(0xFF6E8BA8),
      ),
      (SeaPlace.deep, false) => const SeaLook(
        [Color(0xFF1C3A6E), Color(0xFF30599A)],
        [Color(0xFF17386E), Color(0xFF102A57), Color(0xFF0A1C3E)],
        Color(0xFF2A3550),
      ),
      (SeaPlace.deep, true) => const SeaLook(
        [Color(0xFF050B1E), Color(0xFF0B1A3E)],
        [Color(0xFF0E2450), Color(0xFF0A1A3C), Color(0xFF061029)],
        Color(0xFF17203A),
      ),
      (SeaPlace.kelp, false) => const SeaLook(
        [Color(0xFFCDEDD8), Color(0xFFEEF9EA)],
        [Color(0xFF4FB394), Color(0xFF378F76), Color(0xFF256B59)],
        Color(0xFFD8C08A),
      ),
      (SeaPlace.kelp, true) => const SeaLook(
        [Color(0xFF08202A), Color(0xFF133C42)],
        [Color(0xFF17544A), Color(0xFF103F39), Color(0xFF0A2C29)],
        Color(0xFF40513C),
      ),
      (SeaPlace.volcano, false) => const SeaLook(
        [Color(0xFFFFC9AA), Color(0xFFFFE9DA)],
        [Color(0xFF3D86B4), Color(0xFF2B648C), Color(0xFF1B4363)],
        Color(0xFF4A3F4C),
      ),
      (SeaPlace.volcano, true) => const SeaLook(
        [Color(0xFF1A0E22), Color(0xFF3A1D36)],
        [Color(0xFF1B3A5A), Color(0xFF132B45), Color(0xFF0C1D31)],
        Color(0xFF2A222E),
      ),
      (SeaPlace.sunken, false) => const SeaLook(
        [Color(0xFFB4EAE6), Color(0xFFE4F8F6)],
        [Color(0xFF43BFBB), Color(0xFF2C9A9D), Color(0xFF1D757C)],
        Color(0xFFE6D3A6),
      ),
      (SeaPlace.sunken, true) => const SeaLook(
        [Color(0xFF071A30), Color(0xFF10344C)],
        [Color(0xFF145660), Color(0xFF0F424B), Color(0xFF0A2F36)],
        Color(0xFF3F4F4A),
      ),
      (SeaPlace.sunset, false) => const SeaLook(
        [Color(0xFFFF9E7A), Color(0xFFFFD3B0)],
        [Color(0xFFD9789C), Color(0xFFA45E99), Color(0xFF6E4488)],
        Color(0xFFF2C2A8),
      ),
      (SeaPlace.sunset, true) => const SeaLook(
        [Color(0xFF231547), Color(0xFF4A2864)],
        [Color(0xFF5A3A7C), Color(0xFF432B63), Color(0xFF2D1D49)],
        Color(0xFF5A405E),
      ),
    };
  }
}

/// A sea's sky (top, horizon), its three water bands and its floor.
class SeaLook {
  const SeaLook(this.sky, this.water, this.floor);

  final List<Color> sky;
  final List<Color> water;
  final Color floor;
}

/// 5.3 Sizes of Gret (feature 003). All mascot layers share one 240×200 canvas so outfits and
/// other species line up (spec FR-020).
class AppMascot {
  AppMascot._();

  /// Mascots are square drawings (spec 030); desks are laid out in these units.
  static const double canvasWidth = 240;
  static const double canvasHeight = 240;

  /// Gret's desk (spec 021): the desk and prop drawings share a 312×230 canvas in mascot units
  /// (assets/scene, scene_art.py); its top edge at y 64 lines up with this share of the mascot's
  /// height, below the mouth, so the face stays visible.
  static const double deskCanvasWidth = 312;
  static const double deskCanvasHeight = 230;
  static const double deskTopY = 64;
  static const double deskTopOnMascot = 0.74;

  /// Gret's home ledges beside Gret (spec 021): width as a share of the scene, at most this, and
  /// how far below Gret's centre they sit (alignment units).
  static const double homeLedgeShare = 0.33;
  static const double homeLedgeMax = 170;
  static const double homeLedgeDrop = 0.12;

  static const double hero = 132;
  static const double full = 180;
  static const double compact = 120;
  static const double small = 72;

  /// Height of the sea scene variants.
  static const double heroSceneHeight = 210;

  /// Hôm nay (spec 010): the sea fills the whole screen and stays still, with a lower sky
  /// ([todaySkyShare]) so little empty sky shows under the header; Gret swims just under the
  /// surface at about 33% of the height, and the floating cards start at [todayCardsTop] of it.
  static const double todaySkyShare = 0.22;
  static const Alignment todayGretAlignment = Alignment(0, -0.34);
  static const double todayCardsTop = 0.41;
  static const double compactSceneHeight = 170;

  /// Speech-bubble tail and thought-bubble dots.
  static const Size bubbleTail = Size(16, 8);
  static const double thoughtDotLarge = 10;
  static const double thoughtDotSmall = 6;

  /// Gret grows a little while reacting to a quiz answer.
  static const double reactionScale = 1.12;

  /// How far Gret turns (in full turns) when it bats a distraction away.
  static const double wiggleTurns = 0.03;

  /// Countdown ring over the focus sea: a share of the scene height, within these bounds.
  static const double focusRingShare = 0.42;

  /// The disc behind the countdown (spec 033 fix): the water line and the moon pass behind the
  /// text, so it keeps enough of its own background to stay readable.
  static const double focusDiscAlpha = 0.88;
  static const double focusDiscInset = 12;
  static const double focusRingMin = 140;
  static const double focusRingMax = 220;
}

/// 5.3 Story-style onboarding: progress segments at the top (one per page).
class AppStory {
  AppStory._();

  static const double segmentHeight = 3;
  static const double segmentGap = 4;
}

/// 5.3 Lively buttons (button styles 1–3, 5): gradient pill, breathing, bubbles, sticker chips.
class AppButton {
  AppButton._();

  /// Spec 026: primary buttons are a subtle blue gradient (135°) with a light top highlight; they
  /// shrink to [pressScale] while pressed and their glow tightens from [glowBlur]/[glowOffset] to
  /// [glowBlurPressed]/[glowOffsetPressed]. [glowAlpha] is for older glows (ripple "+").
  static const double pressScale = 0.97;
  static const double glowAlpha = 0.32;
  static const double glowBlur = 20;
  static const double glowOffset = 8;
  static const double glowBlurPressed = 10;
  static const double glowOffsetPressed = 3;

  /// Glass button height, round icon buttons (also the minimum touch target) and their glyph.
  static const double glass = 48;
  static const double icon = 44;
  static const double iconGlyph = 22;

  /// One option of the pill segments (spec 027).
  static const double segment = 40;

  /// Hero buttons (Bắt đầu) use the large text from this height up; others are [compact].
  static const double heroHeight = 64;
  static const double compact = 52;
  static const double breathScale = 1.04;
  static const double disabledFace = 0.12;
  static const double disabledText = 0.38;

  static const int bubbleCount = 7;
  static const double bubbleMin = 6;
  static const double bubbleSpread = 7;
  static const double bubbleRise = 70;
  static const double bubbleAlpha = 0.75;

  /// Round "+" button (style F): its size, and the rings that ripple out from it: how many
  /// pulses when there are habits already, how far they grow, how strong they start.
  static const double fab = 60;
  static const int ripplePulses = 3;
  static const double rippleScale = 1.5;
  static const double rippleAlpha = 0.6;
  static const double rippleStroke = 2;

  /// Sticker chips: selected border and how far (radians) they wiggle.
  static const double chipBorder = 2;
  static const double chipWiggle = 0.10;
}

/// 5.2 Font family declared in pubspec.yaml (spec 026): Nunito, a rounded sans with full
/// Vietnamese support, for headings and text alike (weights 600/700/800).
class AppFonts {
  AppFonts._();

  static const String heading = 'Nunito';
  static const String body = heading;
}

/// 5.1 Tab shell (spec 010): the floating tab bar.
class AppShell {
  AppShell._();

  /// Floating tab bar (spec 026, Main board): [tabBarHeight] high and at most [maxWidth] wide,
  /// [bottomInset] above the bottom edge; the selected tab sits in a [pillWidth] × [pillHeight]
  /// gradient pill, the others are [itemWidth] wide.
  static const double tabBarHeight = 64;
  static const double maxWidth = 294;
  static const double bottomInset = 16;
  static const double barPadding = 8;
  static const double pillWidth = 76;
  static const double pillHeight = 48;
  static const double itemWidth = 64;

  /// With the fourth tab "Bạn bè" (spec 034, Feed board).
  static const double maxWidthFour = 326;

  /// With the hold-to-start button in the middle (lead's request, 2026-12-05): as wide as the
  /// screen allows, so four or five tabs and the button fit.
  static const double maxWidthWithCentre = 420;

  /// The hold-to-start button ([AppHold.barButton]) rises this far above the bar and ends 4 dp
  /// above its bottom edge (lead's request, 2026-12-05: a bigger button).
  static const double centreLift = AppHold.barButton - tabBarHeight + 4;
}

/// 5.1 Hôm nay (spec 027, Main board): day pills, stat cards, the blue card's segments, habit rows
/// and ticks. [fieldBorder] and [fieldPadding] are still used by the clarity card.
class AppToday {
  AppToday._();

  static const double statIcon = 36;

  /// The header's line of numbers (2026-12-05): streak, minutes focused, distractions.
  static const double headerStatIcon = 14;

  /// The ring with n/m done in the blue card, and how long a habit name may be in Gret's bubble.
  static const double ring = 52;
  static const double ringStroke = 5;

  /// The ring's track, 55% white: 3:1 on the blue card in light and dark (lead's review,
  /// 2026-12-05). That is almost as light as the done arc ([segmentDone]), so a [ringGap] keeps the
  /// two apart: the arc then lies on the card only.
  static const Color ringTrack = Color(0x8CFFFFFF);
  static const double ringGap = 4;
  static const int bubbleNameMax = 24;

  /// Habit rows inside the blue card; the next one gets a light outline.
  static const BorderRadius rowInCardBorder = BorderRadius.all(Radius.circular(16));
  static const double nextOutline = 1.5;

  /// Text on the blue card (lead's review, 2026-12-05: under 4.5:1 on the light card before).
  /// Secondary text is 85% white and the next habit's minutes a pale cyan; habit rows are a navy
  /// inset, darker than the card, so text in them keeps 4.5:1 too.
  static const Color cardCaption = Color(0xD9FFFFFF);
  static const Color nextText = Color(0xFFC2EBFB);
  static const Color rowInCard = Color(0x4D0A2A6B);

  /// Góc của Gret on the header: Android's 48 dp touch target.
  static const double cornerButton = 48;

  /// One segment per habit due today in the blue card: done (light wave) and not yet.
  static const double segment = 8;
  static const Color segmentDone = Color(0xFF9FDCF7);
  static const Color segmentTodo = Color(0x40FFFFFF);

  /// Habit rows: corner radius, icon tile and the round tick (done: bright cyan).
  static const double rowRadius = 20;
  static const double rowIcon = 40;
  static const double tick = 30;

  /// The tick is a checkbox: Android's 48 dp touch target around the 30 dp circle.
  static const double tickTarget = 48;
  static const List<Color> tickDone = [Color(0xFF6FE0FF), Color(0xFF2BB5E6)];
  static const Color tickDoneText = Color(0xFF04202B);

  /// The plan sheet's ring (FocusSetup board).
  static const double planRing = 168;
  static const double planRingStroke = 10;

  static const double fieldRadius = 16;
  static const BorderRadius fieldBorder = BorderRadius.all(Radius.circular(fieldRadius));
  static const double fieldPadding = 10;
}

/// 4.2 Thành tích (spec 027, Achievements board): Gret in the summary card and the hexagons.
class AppAchievements {
  AppAchievements._();

  /// Spec 031 (Achievements2 board): the blue summary card and one row per level.
  static const double trophyBox = 52;
  static const double trophyRadius = 18;
  static const double summaryRadius = 26;
  static const double bar = 8;
  static const Color barFill = Color(0xFF9FEAFF);
  static const Color barTrack = Color(0x47FFFFFF);
  static const double ring = 56;
  static const double ringStroke = 5;
}

/// 6.1 Cài đặt (spec 027, Settings board): icon tiles and the guest's sign-in pill.
class AppSettings {
  AppSettings._();

  static const double iconTile = 40;
  static const double signInButton = 132;
  static const double signInHeight = 40;
}

/// 3.5 Diji (spec 032, Diji boards): the drawing's sizes, the settings tiles and the return ring.
class AppDiji {
  AppDiji._();

  static const double sheet = 88;
  static const double settings = 72;
  static const double chip = 32;
  static const double back = 150;
  static const double ring = 190;
  static const double ringStroke = 14;
  static const double pickHeight = 260;
  static const double pickRadius = 28;
  static const double optionRadius = 22;
}

/// 4.3, 4.4 Term goals and milestones (spec 033, DijiGoals to MilestoneDone boards).
class AppGoals {
  AppGoals._();

  static const double diji = 72;
  static const double dijiSmall = 24;
  static const double dijiResult = 130;
  static const double dot = 24;
  static const double line = 2;
  static const double bar = 14;
  static const double marker = 3;
  static const double markerHeight = 24;
  static const double iconTile = 48;
  static const double photoThumb = 56;
  static const double photoHeight = 200;
  static const double gret = 150;
}

/// 6.4 Bạn bè (spec 034; Feed, SendPhoto and Profile boards).
class AppFriends {
  AppFriends._();

  /// Avatar circle with its ring, the small one on a photo and the plus badge.
  static const double avatar = 64;
  static const double avatarSmall = 32;
  static const double avatarRing = 3;
  static const double badge = 22;

  /// How strongly an avatar left out of a photo's recipients shows.
  static const double unchosen = 0.45;
  static const double rowHeight = 96;

  /// Photo cards: width to height of a feed photo and of the send preview. The feed photo is a
  /// full-bleed 4:5 portrait, Instagram's (lead, 2026-12-06: "Rạn san hô của nhóm").
  static const double photoAspect = 4 / 5;
  static const double previewAspect = 350 / 390;
  static const double photoRadius = 28;
  static const double photoHeight = 240;

  /// The profile grid and the closing card.
  static const int gridColumns = 3;
  static const double gridGap = 8;
  static const double endGret = 64;
  static const double profileAvatar = 80;

  /// The dark chip laid over a photo, readable on any picture.
  static const Color photoChip = Color(0xB3101828);

  /// The feed's sea band (2026-12-06): its corner, and the ring round a friend who has a photo in
  /// the feed (sun, like a story ring) and round "Bạn" (pale glass). Asleep friends have none.
  static const double bandRadius = 28;
  static const Color newRing = AppColors.sun;
  static const Color plainRing = AppColors.navyGlassBorder;

  /// What a feed photo shows while it loads.
  static const double feedSkeleton = 400;

  /// The navy scrim under the words on a feed photo: 70% from a third of the way down, so white
  /// text keeps 4.5:1 on a white picture, 90% at the bottom.
  static const List<Color> scrim = [Color(0x000A2A6B), Color(0xB30A2A6B), Color(0xE60A2A6B)];
  static const List<double> scrimStops = [0, 0.35, 1];

  /// The label as a sticker on the photo: navy on sun.
  static const Color sticker = AppColors.sun;
  static const Color onSticker = AppColors.navyDeep;

  /// Above this text size the caption and the reactions leave the photo for the space under it,
  /// so they never cover most of the picture. The caption keeps three lines on the photo.
  static const double overlayMaxTextScale = 1.3;
  static const int captionLines = 3;

  /// A double tap's bubbles start from a square this wide round the finger; "Cháy quá" sparks.
  static const double burst = 72;
  static const Color spark = AppSea.sunsetCoral;

  /// The story viewer (phase 2): a bar per photo at the top, done ones white; a tap on the left
  /// third goes back, anywhere else forward; a downward fling this fast closes it.
  static const double storyBar = 3;
  static const double storyBarGap = 4;
  static const Color storyBarDone = AppColors.white;
  static const Color storyBarTodo = AppColors.navyGlassBorder;
  static const double storyPrevious = 1 / 3;
  static const double storyCloseSpeed = 600;
  static const Color storyBackdrop = AppColors.navyDeep;

  /// Profiles (phase 3): the person's big mascot on the sea band; milestones as highlight
  /// circles in a sun ring with their title under them; photos as 3:4 tiles with a small pill.
  static const double profileMascot = 112;
  static const double highlight = 64;
  static const double highlightWidth = 80;
  static const double highlightIcon = 28;
  static const Color highlightRing = AppColors.sun;
  static const double thumbAspect = 3 / 4;
  static const double thumbIcon = 16;
}

/// 3.4 Tổng kết phiên (spec 027, FocusDone board): Gret's width at the top.
class AppSummary {
  AppSummary._();

  static const double gret = 128;
}

/// 5.6 Quán San Hô (feature 006): café colours by day and by night, and where everyone sits
/// (alignments inside the scene; the countdown ring hangs on the wall like a clock).
class AppCafe {
  AppCafe._();

  static const List<Color> wallDay = [Color(0xFFF7D7A6), Color(0xFFE3A96E)];
  static const List<Color> wallNight = [Color(0xFF4A3350), Color(0xFF33233A)];
  static const Color panelDay = Color(0xFFB9733F);
  static const Color panelNight = Color(0xFF4B2E28);
  static const Color floorDay = Color(0xFF8B4E28);
  static const Color floorNight = Color(0xFF2F1D2A);
  static const Color plankDay = Color(0xFF6B3A1E);
  static const Color plankNight = Color(0xFF22131F);
  static const Color counterDay = Color(0xFF6B3A1E);
  static const Color counterNight = Color(0xFF7A4A35);
  static const Color counterTop = Color(0xFFE8A44A);
  static const Color table = Color(0xFFF4EBDD);
  static const Color tableNight = Color(0xFFCFC3B5);
  static const Color frame = Color(0xFFB9733F);
  static const Color frameNight = Color(0xFF6B3A1E);
  static const Color lamp = Color(0xFFFFE08A);
  static const Color cord = Color(0xFF6B3A1E);
  static const List<Color> bunting = [
    Color(0xFFE8604A),
    Color(0xFFFFB74D),
    Color(0xFF4CC9F0),
    Color(0xFF7FCB98),
    Color(0xFFB48CF0),
  ];

  /// Floor starts at this share of the height; the panel band sits just above it.
  static const double floorTop = 0.42;
  static const double panelHeight = 0.07;

  /// Arched windows on the sea (left edge, top, width, height as shares of the scene).
  static const Rect leftWindow = Rect.fromLTWH(0.04, 0.05, 0.20, 0.26);
  static const Rect rightWindow = Rect.fromLTWH(0.76, 0.05, 0.20, 0.26);

  /// The countdown ring on the wall: a share of the scene height, within these bounds, so it
  /// stays between the windows.
  static const double ringShare = 0.34;
  static const double ringMin = 120;
  static const double ringMax = 180;

  /// Greeting chips use these AppHabitColors, in greeting order.
  static const List<int> greetingColours = [0, 6, 7, 9];
  static const double windowFrame = 4;

  static const Alignment owner = Alignment(-0.80, -0.06);
  static const List<Alignment> seats = [
    Alignment(0.80, -0.06),
    Alignment(-0.74, 0.50),
    Alignment(0.74, 0.50),
  ];
  static const Alignment gret = Alignment(0, 0.44);

  /// Character widths as a share of the scene height, within bounds, so a tall phone shows a
  /// fuller café and a small one still fits.
  static const double friendShare = 0.11;
  static const double friendMin = 52;
  static const double friendMax = 76;
  static const double gretShare = 0.17;
  static const double gretMin = 84;
  static const double gretMax = 120;

  /// Tables are a little wider than whoever sits at them.
  static const double friendTableScale = 1.15;
  static const double gretTableScale = 1.25;
  static const double tableHeight = 0.2;

  /// The counter hides only the owner's flippers.
  static const double counterWidthScale = 1.3;
  static const double counterHeight = 28;
  static const double counterOverlap = 0.85;

  // Cosy café (spec 021 user story 2).
  static const Color bulb = Color(0xFFFFF3C2);
  static const Color sunBeam = Color(0x17FFF3C2);
  static const Color lampShade = Color(0xFFE8A44A);
  static const List<double> lampXs = [0.33, 0.67];
  static const Color rug = Color(0xFFE8604A);
  static const Color rugNight = Color(0xFF8A3F45);
  static const Color rugBorder = Color(0xFFFFC93C);

  /// The rug under Gret's desk: centre height, width and height as shares of the scene.
  static const double rugY = 0.75;
  static const double rugWidth = 0.62;
  static const double rugHeight = 0.10;

  /// Plants: hanging pots between the windows and the lamps, big pots in the floor corners.
  static const List<Alignment> hangingPlants = [Alignment(-0.5, -1), Alignment(0.5, -1)];
  static const double hangingPlantShare = 0.085;
  static const List<Alignment> floorPlants = [Alignment(-1.04, 1.02), Alignment(1.04, 1.02)];
  static const double floorPlantShare = 0.17;

  // "Phòng mô hình" look (spec 021 user story 3): backdrop, window sea and where everyone stands
  // on the isometric floor (CafeDioramaPainter's corners).
  static const Color dioramaSky = Color(0xFFBEE3FA);
  static const Color dioramaFloorBg = Color(0xFFF7E3C4);
  static const Color dioramaSkyNight = Color(0xFF0B1E4E);
  static const Color dioramaFloorBgNight = Color(0xFF2A1C3A);
  static const Color dioramaWindowSea = Color(0xFF2F6FD0);
  static const Color dioramaWindowSeaNight = Color(0xFF0B2A5C);
  static const Alignment dioramaOwner = Alignment(-0.42, 0.0);
  static const List<Alignment> dioramaSeats = [
    Alignment(0.42, 0.0),
    Alignment(-0.62, 0.34),
    Alignment(0.62, 0.34),
  ];
  static const Alignment dioramaGret = Alignment(0, 0.56);
  static const double dioramaScale = 0.85;
}

/// 5.5 Bản đồ biển (feature 005): ocean, islands per terrain, fog, and layout sizes.
class AppSeaMap {
  AppSeaMap._();

  /// The open sea by day and by night (spec 030): flat water with soft wave bands.
  static const Color oceanDay = Color(0xFF2F6FD0);
  static const Color oceanNight = Color(0xFF0B2A5C);
  static const Color waveDay = Color(0x261A5CC0);
  static const Color waveNight = Color(0x2606183A);
  static const Color waveCrest = Color(0x40BFE4FF);
  static const double waveGap = 150;

  /// The soft shadow that lifts each island off the water.
  static const Color islandShadow = Color(0x38061B44);
  static const double islandShadowDrop = 14;

  /// Island bands (spec 012), from the outside in: shallow water ([shallowScale] of the outline),
  /// beach (the outline, with a foam line [islandEdge]) and inner land ([innerScale]).
  static const Color coralShallow = Color(0xFF4CC9F0);
  static const Color coralBeach = Color(0xFFF3E3C3);
  static const Color coralInner = Color(0xFF7FD8E0);
  static const Color iceShallow = Color(0xFFB5D4F4);
  static const Color iceBeach = Color(0xFFF4F8FC);
  static const Color iceInner = Color(0xFFCFE8F5);
  static const Color deepShallow = Color(0xFF3B5BA0);
  static const Color deepBeach = Color(0xFF3A4152);
  static const Color deepInner = Color(0xFF262B38);
  static const Color homeShallow = Color(0xFF4CC9F0);
  static const Color homeBeach = Color(0xFFF3E3C3);
  static const Color homeInner = Color(0xFF7CB868);
  static const Color kelpShallow = Color(0xFF7FCBA4);
  static const Color kelpBeach = Color(0xFFD8C08A);
  static const Color kelpInner = Color(0xFF8FBF6A);
  static const Color volcanoShallow = Color(0xFF4A8FB8);
  static const Color volcanoBeach = Color(0xFF3A3A44);
  static const Color volcanoInner = Color(0xFF2B2B33);
  static const Color sunkenShallow = Color(0xFF5CCFC8);
  static const Color sunkenBeach = Color(0xFFE6D3A6);
  static const Color sunkenInner = Color(0xFFB9DCCB);
  static const Color sunsetShallow = Color(0xFFE98AA0);
  static const Color sunsetBeach = Color(0xFFF2C2A8);
  static const Color sunsetInner = Color(0xFFF7D8B8);
  static const Color unknownLand = Color(0xFF2C3E5A);
  static const Color islandEdge = Color(0x66FFFFFF);

  /// The fog opens this far around a bought sea's island (times its larger radius, spec 014).
  static const double boughtClear = 1.35;
  static const double shallowAlpha = 0.35;
  static const double shallowScale = 1.14;
  static const double innerScale = 0.62;

  /// Scenery and sea life colours (spec 012); corals, icebergs, plankton, jellyfish, fish and
  /// bubbles reuse [AppSea].
  static const Color palmTrunk = Color(0xFF8B5A2B);
  static const Color palmLeaf = Color(0xFF1E6B45);
  static const Color coconut = Color(0xFF6B4423);
  static const Color iceShade = Color(0xFFA9CBE3);
  static const Color rock = Color(0xFF6E7480);
  static const Color rockLight = Color(0xFF9AA0AB);
  static const Color ventGlow = Color(0xFFFF9F5A);
  static const Color bush = Color(0xFF4E9A3E);
  static const Color bushLight = Color(0xFF6FB85A);
  static const Color hutWall = Color(0xFFE9D7B0);
  static const Color hutRoof = Color(0xFFB5573A);
  static const Color lighthouse = Color(0xFFF1EFE8);
  static const Color lighthouseBand = Color(0xFFD85A30);
  static const Color lamp = Color(0xFFFFC93C);
  static const Color turtleShell = Color(0xFF3B6D11);
  static const Color turtleSkin = Color(0xFF7BB33A);
  static const Color whale = Color(0xFF2D4A7A);
  static const Color fishEye = Color(0xFF0A2A6B);

  /// Scenery placement (spec 012): [reefPieces] on [reefScale] of the outline; land scenery
  /// between [landInner] and [landOuter] (beach pieces from [beachFrom], grass up to [grassTo]);
  /// nothing within [sceneryClearance] of a landmark or Gret,
  /// land pieces [sceneryGap] apart. Sea life: a few just off each island ([nearSeaScale]) and
  /// one in about [openSeaChance] of the [openSeaCell] squares of open water.
  static const int reefPieces = 12;
  static const double reefScale = 1.07;
  static const double reefSize = 18;
  static const double landSize = 22;
  static const double landInner = 0.2;
  static const double grassTo = 0.52;
  static const double beachFrom = 0.7;
  static const double landOuter = 0.9;
  static const double sceneryClearance = 56;
  static const double sceneryGap = 30;
  static const double seaLifeSize = 22;
  static const double nearSeaScale = 1.4;
  static const double openSeaCell = 260;
  static const double openSeaChance = 0.4;
  static const int openSeaSeed = 11;

  /// Darkness over what is not explored yet, and the soft circles that open it.
  static const Color worldFogDay = Color(0xA60B2254);
  static const Color worldFogNight = Color(0xC7050D24);

  /// The ocean under the fog: the screen behind the world, so its edge does not show.
  static const Color fogOceanDay = Color(0xFF183C7D);
  static const Color fogOceanNight = Color(0xFF06122F);
  static const double worldFogSoftness = 22;
  static const double worldClearMin = 70;
  static const double worldClearMax = 230;
  static const double gretClear = 80;

  static const Color pointFound = Color(0xFFE1F5EE);
  static const Color pointFoundIcon = Color(0xFF085041);
  static const Color pointHidden = Color(0xFF5F5E5A);
  static const Color pointHiddenIcon = Color(0xFFF1EFE8);
  static const Color labelBg = Color(0xBF04142E);
  static const Color labelTitle = Color(0xFFE6F1FB);
  static const Color labelSub = Color(0xFFB5D4F4);
  static const Color unknownLabel = Color(0xFF8A9BB5);
  static const Color controlBg = Color(0x29FFFFFF);
  static const Color controlIcon = Color(0xFFE6F1FB);

  /// World layout: islands on slots around the centre, two unknown seas after the last goal.
  static const double worldSpacing = 440;
  static const double worldMargin = 240;
  static const double islandRadius = 150;
  static const double islandRowGrowth = 46;
  static const int unknownSeas = 2;
  static const int pointColumns = 3;

  /// Width of a habit's landmark drawing (spec 012).
  static const double landmarkSize = 76;
  static const double gretSize = 56;

  /// Zoom: the opening glide ends at [focusScale] on Gret's island.
  static const double minScale = 0.2;
  static const double maxScale = 2.5;
  static const double focusScale = 1.0;
  static const double zoomStep = 1.4;
}

/// 5.4 Góc của Gret (feature 004): rarity colours and preview sizes.
class AppCorner {
  AppCorner._();

  /// 5.4 "Gret của tôi" (spec 031, Wardrobe board): the picture, the three rows and their
  /// thumbnails.
  static const double heroHeight = 330;
  static const double heroRadius = 32;
  static const double rowHeight = 62;
  static const double rowRadius = 22;
  static const double thumb = 38;
  static const double thumbRadius = 12;
  static const int rowThumbs = 3;

  /// Shop (ShopOutfits and ShopScenes boards): the try-on box, the cards and the sea pictures.
  static const double tryOnHeight = 176;
  static const double tryOnRadius = 30;
  static const double tryOnMascot = 150;
  static const double pictureRadius = 18;
  static const double pictureAspect = 1.1;
  static const double seaPictureHeight = 96;
  static const double seaPillWidth = 150;
  static const double pillHeight = 28;
  static const double chipHeight = 36;
  static const double cardMascot = 96;
  static const double cardItem = 72;

  /// Buy sheet (BuySheet board).
  static const double sheetPreviewHeight = 150;
  static const double sheetPreviewRadius = 26;
  static const double sheetMascot = 140;

  /// The café look preview under "Kiểu quán" (spec 021).
  static const double cafePreviewHeight = 120;

  static const List<Color> previewLight = [Color(0xFFCFE8FF), Color(0xFFEAF4FF)];
  static const List<Color> previewDark = [Color(0xFF12294A), Color(0xFF0B1830)];
  static const Color tileLight = Color(0xFFE3EEFB);
  static const Color tileDark = Color(0x14FFFFFF);
}

/// The small white pearl of the redesign (HANDOFF: the blue edge keeps contrast on light cards).
class AppPearl {
  AppPearl._();

  static const double size = 16;
  static const double chipSize = 20;
  static const double edgeWidth = 1.5;
  static const Color face = Color(0xFFFFFFFF);
  static const Color shade = Color(0xFFD7E6FA);
  static const Color edge = Color(0xFF6F9AD3);
}

/// 5.3 Small stat cards next to each other on Hôm nay (clarity ring, streak).
/// 2.1 Hold to start (spec 018): the round button, its blue core, the ring and how far the glow
/// grows.
class AppHold {
  AppHold._();

  static const double button = 76;
  static const double core = 54;
  static const double ring = 5;
  static const double glow = 8;

  /// Spec 027 D6: inside the blue "Tiến độ hôm nay" card the control is a white pill (the Main
  /// board's `.btn-onblue`): white → pale blue face, night-blue text, a dark soft shadow; its
  /// round button is the primary gradient with white text.
  static const double compactButton = 60;
  static const double compactCore = 44;

  /// In the middle of the floating tab bar (lead's requests, 2026-12-05): bigger than the bar,
  /// rising [AppShell.centreLift] above it.
  static const double barButton = 80;
  static const double barCore = 64;
  static const List<Color> onBlueFace = [AppColors.white, Color(0xFFDCE9FA)];
  static const Color onBlueText = AppColors.navyDeep;
  static const Color onBlueSecondary = AppColors.lightTextSecondary;
  static const Color onBlueTrack = AppColors.lightTint;
  static const Color onBlueShadow = Color(0x33000000);
}

/// 5.2 Icon tiles (spec 017, Farmly style): pastel squares behind outline icons.
class AppIconTile {
  AppIconTile._();

  static const double size = 44;
  static const double small = 34;
  static const double cornerShare = 0.32;
  static const double iconShare = 0.5;
  static const double badge = 18;
  static const double badgeOffset = 5;
  static const double tagOffset = 10;
  static const double chevron = 24;
}

class AppStatCard {
  AppStatCard._();

  static const double padding = 12;
  static const double badge = 40;
  static const double ringStroke = 5;
  static const double icon = 22;

  /// How much the streak flame grows when it pops once.
  static const double popScale = 0.25;
}

/// 5.3 Launch screen (spec 011, restyled in spec 027 after the Splash boards; lead's choice after the
/// review, 2026-12-06: "Gret lặn vào biển"): one navy night sea in both modes, the same navy as the
/// system splash so nothing flashes; the DisGret logo rises from the middle where the system splash
/// leaves it, the sea comes up, Gret leaps out of the water with a splash, the name, tagline and a
/// loading line with bubbles arrive, and the screen dives into the app. Positions are on the
/// 390 × 844 board.
class AppLaunch {
  const AppLaunch._({
    required this.sky,
    required this.waveBack,
    required this.waveFront,
    required this.ring,
    required this.mark,
    required this.title,
    required this.tagline,
    required this.pill,
    required this.track,
  });

  final List<Color> sky;
  final Color waveBack;
  final Color waveFront;
  final Color ring;
  final Color mark;
  final Color title;
  final Color tagline;
  final Color pill;
  final Color track;

  /// The night sea; its top is the system splash colour (pubspec flutter_native_splash).
  static const AppLaunch sea = AppLaunch._(
    sky: [Color(0xFF0A2A6B), Color(0xFF08204F), Color(0xFF06122B)],
    waveBack: Color(0xFF0E3A82),
    waveFront: Color(0xFF0A2C66),
    ring: AppColors.darkAccent,
    mark: AppColors.white,
    title: AppColors.white,
    tagline: AppColors.darkTextSecondary,
    pill: Color(0x1AFFFFFF),
    track: Color(0x47FFFFFF),
  );

  /// Stops of the sky gradient, the wave crest, the splash foam and the loading bubbles.
  static const List<double> skyStops = [0, 0.52, 1];
  static const Color crest = Color(0x73FFFFFF);
  static const Color foam = Color(0xFFE6F6FF);
  static const Color bubble = Color(0xFF6FE0FF);

  static const double boardWidth = 390;
  static const double boardHeight = 844;
  static const double logoTop = 196;
  static const double logo = 164;
  static const double gretTop = 508;
  static const double gret = 120;
  static const double pillBottom = 58;
  static const double pillWidth = 210;
  static const double pillHeight = 40;
  static const double titleSize = 40;
  static const double taglineSize = 17;
  static const double pillText = 13;

  /// The front wave's top on the board, where Gret breaks through.
  static const double waterLine = 676;

  /// Shares of the launch time for each part (board keyframes).
  static const Interval logoRise = Interval(0, 0.3, curve: AppEasing.out);
  static const Interval seaIn = Interval(0.1, 0.45, curve: AppEasing.out);
  static const Interval gretLeap = Interval(0.36, 0.7);
  static const Interval splash = Interval(0.42, 0.74);
  static const Interval textIn = Interval(0.55, 0.8, curve: AppEasing.out);

  /// The DisGret mark's size in the system splash, where the logo starts before it moves to its
  /// place: every system splash draws the icon at 288 dp whatever the width, its ring 132.5 across
  /// (530 px of the 1152 px image; 347 px at 2.625 measured on the Pixel 8 emulator, 2026-12-06),
  /// and the ring is 82/120 of the mark.
  static const double systemSplashMark = 194;

  /// How far the sea rises, how deep Gret starts under the water and how high it leaps over its
  /// place (board units), and how far the name and tagline float up.
  static const double seaRise = 120;
  static const double gretDive = 190;
  static const double gretHop = 120;
  static const double textRise = 10;

  /// The loading bubbles: how many bobs during the launch, their size and lift.
  static const int bubbleBobs = 3;
  static const double bubbleSize = 7;
  static const double bubbleLift = 4;

  /// The screen grows this much while it fades into the app, as if diving into the sea.
  static const double diveScale = 1.08;

  /// Once the first frame is on screen, the logo holds still where the system splash left it for
  /// this long, while the system splash fades out, so the hand-over cannot be seen.
  static const Duration handoff = Duration(milliseconds: 300);

  /// The longest the launch screen waits to hear that the first frame is on screen.
  static const Duration shownWaitCap = Duration(seconds: 3);
}

/// 5.3 Motion tokens (feature 003, research R6). Every animated widget renders its end state at
/// once when the system asks to remove animations (spec FR-015).
class AppMotion {
  AppMotion._();

  /// 5.7 Guided tour (spec 022): the spotlight gliding to the next feature.
  static const Duration tourMove = Duration(milliseconds: 420);

  static const Duration entrance = Duration(milliseconds: 280);
  static const Duration entranceStep = Duration(milliseconds: 60);
  static const double entranceOffset = 12;
  static const Duration countUp = Duration(milliseconds: 600);
  static const Duration ringFill = Duration(milliseconds: 700);
  static const Duration seaColour = Duration(milliseconds: 800);
  static const Duration seaLoop = Duration(seconds: 6);
  static const Duration bob = Duration(milliseconds: 2400);
  static const Duration reaction = Duration(milliseconds: 400);
  static const Duration speechBubble = Duration(seconds: 3);

  /// How long an emote (love, wink, proud, surprised) shows before Gret's mood returns (spec 020).
  static const Duration emote = Duration(milliseconds: 2500);

  /// One loop of Gret's work at the desk: the pen crossing the notebook, a page turning (spec 021).
  static const Duration deskLoop = Duration(milliseconds: 3000);

  /// Quán San Hô: a friend replies this long after Gret greets (feature 006).
  static const Duration cafeReplyDelay = Duration(milliseconds: 1500);
  static const Duration seaReady = Duration(milliseconds: 1200);

  /// A story page of the onboarding turns by itself after this long.
  static const Duration storyPage = Duration(seconds: 4);

  /// Focus session: a distraction drifts towards Gret this often, takes [distractionDrift] to
  /// reach Gret and pop; coming back after a real distraction bursts several in
  /// [distractionBurst]. Gret's swat wiggle lasts [wiggle].
  static const Duration distractionEvery = Duration(seconds: 12);
  static const Duration distractionDrift = Duration(milliseconds: 2200);
  static const Duration distractionBurst = Duration(milliseconds: 900);
  static const Duration wiggle = Duration(milliseconds: 420);

  /// The story viewer's fade from one friend's photo to the next (2026-12-06).
  static const Duration storyFade = Duration(milliseconds: 180);

  /// Buttons (spec 026, Emil rules in HANDOFF): press feedback scales to 0.97 over [press] with
  /// [AppEasing.out]; bubbles rise for [bubbleBurst].
  static const Duration press = Duration(milliseconds: 160);

  /// Sheets glide in over [sheet] and leave faster over [sheetExit] ([AppEasing.drawer]).
  static const Duration sheet = Duration(milliseconds: 320);
  static const Duration sheetExit = Duration(milliseconds: 240);

  /// The tab bar's selected pill gliding to another tab (used tens of times a day: kept short).
  static const Duration tabPill = Duration(milliseconds: 240);

  /// Entrances (FadeScaleIn) and the skeleton's light sweep (constant motion, linear).
  static const Duration enter = Duration(milliseconds: 280);
  static const Duration shimmer = Duration(milliseconds: 1600);

  /// [duration], or zero when the system asks to remove animations.
  static Duration of(BuildContext context, Duration duration) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : duration;
  static const Duration bubbleBurst = Duration(milliseconds: 900);

  /// One ring rippling out of the round "+" button (style F).
  static const Duration ripple = Duration(milliseconds: 1800);

  /// Sea map: opening the map glides from the whole world to Gret's island; buttons glide faster.
  static const Duration mapOpen = Duration(milliseconds: 1600);
  static const Duration mapGlide = Duration(milliseconds: 600);

  /// Hold to start (spec 018): hold this long to start; a press shorter than [holdTapLimit]
  /// counts as a tap and shows the hint.
  static const Duration holdToStart = Duration(milliseconds: 1500);
  static const Duration holdTapLimit = Duration(milliseconds: 250);

  /// Launch screen (spec 011): Gret leaps for [launch], then the screen dives in for [launchFade].
  static const Duration launch = Duration(milliseconds: 2000);
  static const Duration launchFade = Duration(milliseconds: 400);
  static const Curve curve = Curves.easeOutCubic;
}

/// 5.1 The night band at the top of Hôm nay, sign-in and the launch screen (spec 027, Main and
/// Login boards): sky, back and front waves; stars, moon and crest are the same in both modes.
/// Shapes are measured on a [width] × [height] board and scale with the screen width.
class AppNight {
  const AppNight._(
    this.sky,
    this.waveBack,
    this.waveFront, {
    required this.floor,
    required this.floorBack,
    Color? skyBottom,
  }) : skyBottom = skyBottom ?? sky;

  /// The sky at the top (also behind the status bar) and where it meets the water.
  final Color sky;
  final Color skyBottom;
  final Color waveBack;
  final Color waveFront;

  /// Hôm nay's sea floor (lead's choice, 2026-12-05): the front and back sand mounds. Warm sand
  /// by day, moonlit blue sand at night.
  final Color floor;
  final Color floorBack;

  static const AppNight light = AppNight._(
    AppColors.navyDeep,
    AppColors.navy,
    Color(0xFF0C3278),
    floor: Color(0xFF34508F),
    floorBack: Color(0xFF29427A),
  );
  static const AppNight dark = AppNight._(
    Color(0xFF06122B),
    Color(0xFF0B2A5C),
    Color(0xFF08224B),
    floor: Color(0xFF2A4272),
    floorBack: Color(0xFF213865),
  );

  /// By day in light mode the band shows the day sea (spec 028).
  static const AppNight day = AppNight._(
    Color(0xFF7CC4FF),
    AppScene.dayWaveBack,
    AppScene.dayWaveFront,
    floor: Color(0xFFEBCF94),
    floorBack: Color(0xFFD6B47A),
    skyBottom: Color(0xFF2F6FD0),
  );

  static AppNight of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  /// Navy glass under the white header on the day sky, for contrast (about 5:1).
  static const Color dayHeader = Color(0x8C0A2A6B);

  static const Color star = AppColors.darkText;
  static const Color crest = Color(0x8CFFFFFF);
  static const Color arc = Color(0x2EFFFFFF);

  static const double width = 390;
  static const double height = 260;

  /// Where the page's rounded sheet starts over the band, and how round its top is.
  static const double sheetTop = 226;
  static const double sheetCurve = 34;

  /// Hôm nay (lead's request, 2026-12-05): Gret swims in the middle, and Gret, the waves, the sun
  /// and the moon sit [todayDrop] lower than on the board, leaving room for two lines of Gret's
  /// speech bubble between the header and Gret. The sheet starts no higher than
  /// [todayMinSheetTop]; below that the sea grows into whatever the cards leave free, up to
  /// [todaySeaShare] of the screen.
  static const double todayGretLeft = (width - gretWidth) / 2;
  static const double todayDrop = 76;
  static const double todayMinSheetTop = 276;

  /// The header keeps its size in dp while the band scales with the screen's width, so on a
  /// narrow phone Gret drops further, keeping its frame at least this many dp under the band's top.
  static const double todayMinGretTop = gretTop + todayDrop;

  /// Lines of Gret's speech the sky keeps room for: two at the normal text size, three once the
  /// system text is at least [bigTextFrom] times larger (lead's review, 2026-12-05).
  static const int bubbleLines = 2;
  static const int bubbleLinesBig = 3;
  static const double bigTextFrom = 1.15;
  static const double todaySeaShare = 0.62;

  /// How wide Gret's bubble may grow on the board, centred over Gret.
  static const double bubbleWidth = 300;

  /// Life under the water on Hôm nay: rising bubbles, fish and light, one seamless loop.
  static const Duration lifeLoop = Duration(seconds: 24);
  static const Color lifeLight = Color(0xFFFFFFFF);
  static const Color fish = Color(0x59FFFFFF);
  static const Color fishBright = Color(0xFFFFB25B);
  static const Color fishEye = Color(0xFF0B2A5C);

  /// Hôm nay's sea floor: how thick the sand is over the sheet's curve (board units; the kelp is
  /// the home sea's), and the narrowest Gret's home ledges may get before they are left out of a
  /// very short sea.
  static const double floorSand = 16;
  static const double homeMinWidth = 72;

  /// Gret on the band: left/top and width on the board.
  static const double gretLeft = 208;
  static const double gretTop = 66;
  static const double gretWidth = 112;

  /// Waves drift sideways and Gret bobs, only with animations allowed.
  static const Duration driftBack = Duration(seconds: 9);
  static const Duration driftFront = Duration(seconds: 7);
  static const Duration bob = Duration(milliseconds: 4200);
  static const double driftBackBy = -16;
  static const double driftFrontBy = 14;
  static const double bobBy = 4;
}

/// 5.3 Easing curves (spec 026, HANDOFF motion rules). Never ease-in for UI.
class AppEasing {
  AppEasing._();

  /// Strong ease-out: press feedback, entrances.
  static const Curve out = Cubic(0.23, 1, 0.32, 1);

  /// Strong ease-in-out: things moving on screen (the tab pill).
  static const Curve inOut = Cubic(0.77, 0, 0.175, 1);

  /// iOS-like drawer curve: sheets.
  static const Curve drawer = Cubic(0.32, 0.72, 0, 1);

  /// Entrances start from this scale with opacity 0 (never from scale 0).
  static const double enterScale = 0.95;
}

/// 5.2 Frosted glass (spec 026). CSS blur(18px) is about sigma 9. The blur is off on the web and
/// when the app is built with `--dart-define=DISGRET_SOLID_GLASS=true` (weak emulators); glass
/// then paints the solid colour the glass has over the page (research R3).
class AppGlass {
  AppGlass._();

  static const double sigma = 9;
  static const bool solidFlag = bool.fromEnvironment('DISGRET_SOLID_GLASS');
  static const bool blurByDefault = !kIsWeb && !solidFlag;
}

/// 5.2 Redesign tokens with no Material role (spec 026, data-model.md): glass, nav, edge, tint,
/// blue card, button gradient, glow, sky, skeleton bones and the page wash. Read with [AppTokens.of].
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.glass,
    required this.glassSolid,
    required this.nav,
    required this.navSolid,
    required this.edge,
    required this.tint,
    required this.blueCard,
    required this.blueCardEdge,
    required this.gradientStart,
    required this.gradientEnd,
    required this.glow,
    required this.shadow,
    required this.sky,
    required this.bone,
    required this.pageTop,
    required this.pageBottom,
  });

  /// Glass surface (translucent) and the same surface as it looks over the page (fallback).
  final Color glass;
  final Color glassSolid;

  /// The tab bar's glass and its fallback.
  final Color nav;
  final Color navSolid;

  /// Thin bright edge of glass pieces.
  final Color edge;

  /// Faint primary wash (selected chips, inactive day chips).
  final Color tint;

  /// The blue "Tiến độ hôm nay" card and its edge.
  final Color blueCard;
  final Color blueCardEdge;

  /// Primary button gradient (tokens g1, g2) and the glow under it.
  final Color gradientStart;
  final Color gradientEnd;
  final Color glow;

  final Color shadow;
  final Color sky;
  final Color bone;

  /// The page behind glass, from top to bottom ([SkyBackdrop]).
  final Color pageTop;
  final Color pageBottom;

  static const AppTokens light = AppTokens(
    glass: AppColors.lightGlass,
    glassSolid: AppColors.lightSurface,
    nav: AppColors.lightNav,
    navSolid: AppColors.lightNavSolid,
    edge: AppColors.lightEdge,
    tint: AppColors.lightTint,
    blueCard: AppColors.lightBlueCard,
    blueCardEdge: AppColors.lightBlueCardEdge,
    gradientStart: AppColors.navyButtonStart,
    gradientEnd: AppColors.navyButtonEnd,
    glow: AppColors.lightGlow,
    shadow: AppColors.shadowLight,
    sky: AppColors.lightSky,
    bone: AppColors.lightBone,
    pageTop: AppColors.lightPageTop,
    pageBottom: AppColors.lightPageBottom,
  );

  static const AppTokens dark = AppTokens(
    glass: AppColors.darkGlass,
    glassSolid: AppColors.darkSurface,
    nav: AppColors.darkNav,
    navSolid: AppColors.darkNavSolid,
    edge: AppColors.darkEdge,
    tint: AppColors.darkTint,
    blueCard: AppColors.darkBlueCard,
    blueCardEdge: AppColors.darkBlueCardEdge,
    gradientStart: AppColors.darkButtonStart,
    gradientEnd: AppColors.darkButtonEnd,
    glow: AppColors.darkGlow,
    shadow: AppColors.shadowDark,
    sky: AppColors.darkSky,
    bone: AppColors.darkBone,
    pageTop: AppColors.darkPageTop,
    pageBottom: AppColors.darkPageBottom,
  );

  /// The tokens of the current theme (the light ones for a bare theme, e.g. in a test).
  static AppTokens of(BuildContext context) => Theme.of(context).extension<AppTokens>() ?? light;

  /// Primary button face: g1 → g2 at 135°.
  LinearGradient get buttonGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  /// The soft shadow under glass (tokens shadow: 0 8px 28px).
  List<BoxShadow> get softShadow => [
    BoxShadow(color: shadow, blurRadius: 28, offset: const Offset(0, 8)),
  ];

  @override
  AppTokens copyWith({Color? glass, Color? glassSolid, Color? nav, Color? navSolid}) => AppTokens(
    glass: glass ?? this.glass,
    glassSolid: glassSolid ?? this.glassSolid,
    nav: nav ?? this.nav,
    navSolid: navSolid ?? this.navSolid,
    edge: edge,
    tint: tint,
    blueCard: blueCard,
    blueCardEdge: blueCardEdge,
    gradientStart: gradientStart,
    gradientEnd: gradientEnd,
    glow: glow,
    shadow: shadow,
    sky: sky,
    bone: bone,
    pageTop: pageTop,
    pageBottom: pageBottom,
  );

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      glass: mix(glass, other.glass),
      glassSolid: mix(glassSolid, other.glassSolid),
      nav: mix(nav, other.nav),
      navSolid: mix(navSolid, other.navSolid),
      edge: mix(edge, other.edge),
      tint: mix(tint, other.tint),
      blueCard: mix(blueCard, other.blueCard),
      blueCardEdge: mix(blueCardEdge, other.blueCardEdge),
      gradientStart: mix(gradientStart, other.gradientStart),
      gradientEnd: mix(gradientEnd, other.gradientEnd),
      glow: mix(glow, other.glow),
      shadow: mix(shadow, other.shadow),
      sky: mix(sky, other.sky),
      bone: mix(bone, other.bone),
      pageTop: mix(pageTop, other.pageTop),
      pageBottom: mix(pageBottom, other.pageBottom),
    );
  }
}

/// 5.2 Icon nét mảnh dùng trong app. Gom một chỗ để sau này đổi bộ icon chỉ sửa ở đây.
class AppIcons {
  AppIcons._();

  static const IconData home = Icons.home_outlined;
  static const IconData reels = Icons.play_circle_outline_rounded;
  static const IconData focus = Icons.timer_outlined;
  static const IconData name = Icons.badge_outlined;
  // 6.3 Tài khoản và đồng bộ (spec 016).
  static const IconData account = Icons.account_circle_outlined;
  // 6.4 Bạn bè (spec 034).
  static const IconData unchecked = Icons.radio_button_unchecked_rounded;
  static const IconData friends = Icons.people_outline_rounded;
  static const IconData addFriend = Icons.person_add_alt_rounded;
  static const IconData send = Icons.send_rounded;
  static const IconData reactFire = Icons.local_fire_department_outlined;
  static const IconData reactCheer = Icons.favorite_border_rounded;
  static const IconData reactGreat = Icons.thumb_up_alt_outlined;
  static const IconData copy = Icons.copy_rounded;
  static const IconData brokenPhoto = Icons.broken_image_outlined;
  static const IconData offline = Icons.cloud_off_outlined;
  static const IconData documents = Icons.badge_outlined;
  static const IconData sync = Icons.sync_rounded;
  static const IconData signOut = Icons.logout_rounded;
  static const IconData showPassword = Icons.visibility_outlined;
  static const IconData hidePassword = Icons.visibility_off_outlined;
  static const IconData privacy = Icons.lock_outline_rounded;

  /// 5.6 Study places: Gret's sea and Quán San Hô.
  static const IconData sea = Icons.waves_rounded;
  static const IconData cafe = Icons.local_cafe_outlined;
  static const IconData habits = Icons.task_alt_rounded;
  static const IconData settings = Icons.settings_outlined;
  static const IconData goal = Icons.flag_outlined;
  static const IconData play = Icons.play_arrow_rounded;
  static const IconData star = Icons.star_outline_rounded;
  static const IconData starFilled = Icons.star_rounded;
  static const IconData blocked = Icons.block_outlined;
  static const IconData distraction = Icons.notifications_paused_outlined;
  static const IconData away = Icons.logout_rounded;
  static const IconData schedule = Icons.schedule_rounded;
  static const IconData replay = Icons.restart_alt_rounded;
  static const IconData check = Icons.check_circle_outline_rounded;
  static const IconData missing = Icons.highlight_off_rounded;
  static const IconData permissions = Icons.shield_outlined;
  static const IconData intervention = Icons.front_hand_outlined;
  static const IconData breakTime = Icons.coffee_outlined;
  static const IconData add = Icons.add_rounded;
  static const IconData more = Icons.more_vert_rounded;
  static const IconData streak = Icons.local_fire_department_outlined;
  static const IconData note = Icons.edit_note_rounded;
  static const IconData demoData = Icons.auto_awesome_outlined;
  static const IconData deleteAll = Icons.delete_forever_outlined;
  static const IconData stats = Icons.bar_chart_rounded;
  static const IconData reelStats = Icons.movie_outlined;

  // 4.1, 4.2 Habit tracker.
  static const IconData done = Icons.check_rounded;
  static const IconData freeze = Icons.ac_unit_rounded;
  static const IconData minimal = Icons.hourglass_bottom_rounded;
  static const IconData strength = Icons.trending_up_rounded;
  static const IconData badge = Icons.military_tech_outlined;
  static const IconData identity = Icons.person_outline_rounded;
  static const IconData place = Icons.place_outlined;

  /// Hôm nay (spec 025): the round "change plan" button between the habit and duration fields,
  /// and the clock on the task tickets.
  static const IconData swapPlan = Icons.swap_horiz_rounded;
  static const IconData tune = Icons.tune_rounded;

  /// The plane flying along the Hôm nay route (spec 025).
  static const IconData journey = Icons.flight_rounded;
  static const IconData clock = Icons.schedule_rounded;

  /// Leaving the app during a session (Hôm nay "Xao nhãng", spec 027).
  static const IconData phone = Icons.smartphone_outlined;
  static const IconData cue = Icons.link_rounded;
  static const IconData reminder = Icons.info_outline_rounded;
  static const IconData clearMark = Icons.undo_rounded;
  static const IconData previous = Icons.chevron_left_rounded;
  static const IconData next = Icons.chevron_right_rounded;
  static const IconData close = Icons.close_rounded;
  static const IconData back = Icons.arrow_back_rounded;

  /// 1.1 Quiz answer cards, one icon per motivation type.
  static const IconData motivationMoney = Icons.savings_outlined;
  static const IconData motivationFamily = Icons.family_restroom_rounded;
  static const IconData motivationCareer = Icons.work_outline_rounded;
  static const IconData motivationProveYourself = Icons.emoji_events_outlined;
  static const IconData motivationFreedom = Icons.explore_outlined;
  static const IconData motivationGrowth = Icons.lightbulb_outline_rounded;
  static const IconData motivationContribution = Icons.volunteer_activism_outlined;

  /// 1.1 Quiz answer cards for the questions that are not about reasons (spec 015).
  static const IconData quizFormat = Icons.smart_display_outlined;
  static const IconData quizTone = Icons.graphic_eq_rounded;
  static const IconData quizMessenger = Icons.record_voice_over_outlined;
  static const IconData quizScenario = Icons.touch_app_outlined;
  static const IconData quizBlocker = Icons.hourglass_empty_rounded;
  static const IconData quizGoal = Icons.flag_outlined;
  static const IconData quizAvoid = Icons.visibility_off_outlined;
  static const IconData quizUnsure = Icons.help_outline_rounded;

  /// 5.4 Góc của Gret: the wardrobe button and pearls.
  static const IconData wardrobe = Icons.checkroom_rounded;
  static const IconData pearl = Icons.bubble_chart_outlined;
  static const IconData clarity = Icons.water_drop_outlined;

  /// 5.5 Bản đồ biển: the map segment and the discovery points.
  static const IconData map = Icons.map_outlined;
  static const IconData zoomOut = Icons.remove_rounded;
  static const IconData locate = Icons.my_location_rounded;

  /// Sticker chips: time of day filters.
  static const IconData allDay = Icons.apps_rounded;
  static const IconData morning = Icons.wb_sunny_outlined;
  static const IconData afternoon = Icons.wb_twilight_rounded;
  static const IconData evening = Icons.nightlight_outlined;
  static const IconData pointHidden = Icons.question_mark_rounded;
  static const IconData fishCave = Icons.set_meal_outlined;
  static const IconData shipwreck = Icons.sailing_outlined;
  static const IconData kelpGarden = Icons.grass_rounded;
  static const IconData treasure = Icons.diamond_outlined;
  static const IconData coralTemple = Icons.account_balance_outlined;
  static const IconData oldAnchor = Icons.anchor_rounded;

  /// 5.3 Where Gret pops a distraction.
  static const IconData sparkle = Icons.auto_awesome_rounded;

  /// 5.3 Distractions Gret bats away during a focus session: a reel, a notification, a message.
  static const List<IconData> distractions = [
    Icons.play_circle_outline_rounded,
    Icons.notifications_none_rounded,
    Icons.chat_bubble_outline_rounded,
  ];

  /// Icon chọn cho thói quen. Thói quen chỉ lưu tên (khoá) để bản release lược được font icon;
  /// khoá "book" là icon mặc định (Habit.defaultIcon).
  /// Thói quen cũng có thể dùng emoji thay cho icon, xem lib/data/habit_icon_catalog.dart.
  static const Map<String, IconData> habitIcons = {
    'book': Icons.menu_book_rounded,
    'edit': Icons.edit_outlined,
    'reading': Icons.auto_stories_outlined,
    'code': Icons.code_rounded,
    'language': Icons.translate_rounded,
    'math': Icons.calculate_outlined,
    'science': Icons.science_outlined,
    'idea': Icons.lightbulb_outline_rounded,
    'school': Icons.school_outlined,
    'laptop': Icons.laptop_mac_rounded,
    'brush': Icons.brush_outlined,
    'camera': Icons.photo_camera_outlined,
    'music': Icons.music_note_outlined,
    'headphones': Icons.headphones_rounded,
    'fitness': Icons.fitness_center_rounded,
    'run': Icons.directions_run_rounded,
    'bike': Icons.directions_bike_rounded,
    'walk': Icons.directions_walk_rounded,
    'meditation': Icons.self_improvement_rounded,
    'water': Icons.water_drop_outlined,
    'food': Icons.restaurant_outlined,
    'sleep': Icons.bedtime_outlined,
    'sun': Icons.wb_sunny_outlined,
    'heart': Icons.favorite_outline_rounded,
    'money': Icons.savings_outlined,
    'clean': Icons.cleaning_services_outlined,
    'plant': Icons.local_florist_outlined,
    'phone_off': Icons.phonelink_erase_rounded,
    'call': Icons.call_outlined,
    'task': Icons.task_alt_rounded,
  };

  static IconData habitIcon(String key) => habitIcons[key] ?? habitIcons['book']!;

  // Màn tạo/sửa thói quen (4.1).
  static const IconData calendar = Icons.calendar_month_outlined;
  static const IconData repeatDays = Icons.autorenew_rounded;
  static const IconData alarm = Icons.alarm_rounded;
  static const IconData search = Icons.search_rounded;
  static const IconData arrowForward = Icons.arrow_forward_rounded;
  static const IconData bell = Icons.notifications_none_rounded;

  /// 3.5 Diji (spec 032).
  static const IconData quietHours = Icons.nightlight_outlined;
  static const IconData clip = Icons.smart_display_outlined;
  static const IconData restBreak = Icons.pause_rounded;
  static const IconData diji = Icons.lightbulb_outline_rounded;

  /// 4.3, 4.4 Term goals and milestones (spec 033).
  static const IconData term = Icons.school_outlined;
  static const IconData milestone = Icons.flag_outlined;
  static const IconData minus = Icons.remove_rounded;
  static const IconData milestoneStudy = Icons.menu_book_outlined;
  static const IconData milestoneHealth = Icons.local_fire_department_outlined;
  static const IconData milestoneWork = Icons.edit_outlined;
  static const IconData milestonePersonal = Icons.star_outline_rounded;
  static const IconData photoLibrary = Icons.photo_library_outlined;
  static const IconData camera = Icons.photo_camera_outlined;
  static const IconData delete = Icons.delete_outline_rounded;
  static const IconData keepTarget = Icons.track_changes_rounded;
  static const IconData lowerTarget = Icons.tune_rounded;
  static const IconData threshold = Icons.timer_outlined;
  static const IconData archive = Icons.inventory_2_outlined;
  static const IconData deleteHistory = Icons.delete_sweep_outlined;
  static const IconData skip = Icons.skip_next_rounded;
  static const IconData editValue = Icons.edit_outlined;
  static const IconData skipDash = Icons.remove_rounded;
  static const IconData report = Icons.insert_chart_outlined_rounded;
  static const IconData dragHandle = Icons.drag_indicator_rounded;
  static const IconData lock = Icons.lock_outline_rounded;

  /// Email fields (spec 027, Login board).
  static const IconData mail = Icons.mail_outline_rounded;
  static const IconData trophy = Icons.emoji_events_outlined;
  static const IconData myHabits = Icons.format_list_bulleted_rounded;
  static const IconData dropdown = Icons.keyboard_arrow_down_rounded;

  /// Icon trên huy hiệu của 9 cấp thành tích (màn Thành tích, 4.2).
  static const List<IconData> levelIcons = [
    Icons.eco_outlined,
    Icons.local_florist_outlined,
    Icons.park_outlined,
    Icons.directions_run_rounded,
    Icons.bolt_rounded,
    Icons.local_fire_department_outlined,
    Icons.diamond_outlined,
    Icons.workspace_premium_outlined,
    Icons.emoji_events_outlined,
  ];
  static const IconData details = Icons.insights_rounded;
}

/// 5.2 ThemeData sáng và tối (Material 3, font Be Vietnam Pro).
class AppTheme {
  AppTheme._();

  /// For text and controls drawn on the sea's sky or the café wall, which follow the clock
  /// rather than dark mode (spec 013): light by day, dark by night.
  static ThemeData forSky({required bool night}) => night ? dark : light;

  static final ThemeData light = _build(_lightScheme);
  static final ThemeData dark = _build(_darkScheme);

  // primary: nút chính. secondary: chữ link, tab/chip/ô tick đang chọn (cần đủ tương phản
  // để đọc). tertiary: màu nhấn cho vòng streak, vòng/thanh tiến độ, điểm sức mạnh.
  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.white,
    // Links and selected items use a deeper blue so they read on the light background.
    secondary: AppColors.lightLink,
    onSecondary: AppColors.white,
    tertiary: AppColors.lightAccent,
    onTertiary: AppColors.white,
    error: AppColors.lightError,
    onError: AppColors.white,
    surface: AppColors.lightBackground,
    onSurface: AppColors.lightText,
    onSurfaceVariant: AppColors.lightTextSecondary,
    surfaceContainerLowest: AppColors.lightSurface,
    surfaceContainerLow: AppColors.lightSurface,
    surfaceContainer: AppColors.lightSurface,
    surfaceContainerHigh: AppColors.lightSurface,
    surfaceContainerHighest: AppColors.lightSurface,
    outline: AppColors.lightOutline,
    outlineVariant: AppColors.lightDivider,
    // Every container pair is set: left out, Flutter reuses the strong colour as the container
    // and the normal text becomes unreadable on it. Primary and error stay solid.
    primaryContainer: AppColors.lightPrimary,
    onPrimaryContainer: AppColors.white,
    secondaryContainer: AppColors.lightSelectedContainer,
    onSecondaryContainer: AppColors.lightText,
    tertiaryContainer: AppColors.lightTertiaryContainer,
    onTertiaryContainer: AppColors.lightText,
    errorContainer: AppColors.lightError,
    onErrorContainer: AppColors.white,
    surfaceTint: Colors.transparent,
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.white,
    secondary: AppColors.darkLink,
    onSecondary: AppColors.darkBackground,
    tertiary: AppColors.darkAccent,
    onTertiary: AppColors.darkBackground,
    error: AppColors.darkError,
    onError: AppColors.darkBackground,
    surface: AppColors.darkBackground,
    onSurface: AppColors.darkText,
    onSurfaceVariant: AppColors.darkTextSecondary,
    surfaceContainerLowest: AppColors.darkSurface,
    surfaceContainerLow: AppColors.darkSurface,
    surfaceContainer: AppColors.darkSurface,
    surfaceContainerHigh: AppColors.darkSurface,
    surfaceContainerHighest: AppColors.darkSurface,
    outline: AppColors.darkOutline,
    outlineVariant: AppColors.darkDivider,
    // Every container pair is set: left out, Flutter reuses the strong colour as the container
    // and the normal text becomes unreadable on it. Primary and error stay solid.
    primaryContainer: AppColors.darkPrimary,
    onPrimaryContainer: AppColors.white,
    secondaryContainer: AppColors.darkSelectedContainer,
    onSecondaryContainer: AppColors.darkText,
    tertiaryContainer: AppColors.darkTertiaryContainer,
    onTertiaryContainer: AppColors.darkText,
    errorContainer: AppColors.darkError,
    onErrorContainer: AppColors.darkBackground,
    surfaceTint: Colors.transparent,
  );

  /// 5.2 (spec 026): Nunito everywhere, bundled in assets/fonts/ as a variable font. Headings 800
  /// (large sizes slightly tighter), titles and labels 700, body 600, as on the redesign boards.
  /// Each style picks its weight on the `wght` axis, so screens should only change the colour,
  /// never the fontWeight.
  static TextTheme _textTheme(ColorScheme scheme) {
    TextStyle font(
      double size,
      FontWeight weight, {
      Color? color,
      double? height,
      double tracking = 0,
    }) {
      return TextStyle(
        fontFamily: AppFonts.heading,
        fontSize: size,
        fontWeight: weight,
        fontVariations: [FontVariation.weight(weight.value.toDouble())],
        color: color ?? scheme.onSurface,
        height: height,
        letterSpacing: tracking,
      );
    }

    const heading = FontWeight.w800;
    const title = FontWeight.w700;
    const body = FontWeight.w600;
    const label = FontWeight.w700;

    return TextTheme(
      displayLarge: font(52, heading, height: 1.1, tracking: -0.8),
      displayMedium: font(42, heading, height: 1.1, tracking: -0.6),
      displaySmall: font(34, heading, height: 1.15, tracking: -0.4),
      headlineLarge: font(28, heading, height: 1.25, tracking: -0.3),
      headlineMedium: font(24, heading, height: 1.25, tracking: -0.2),
      headlineSmall: font(21, heading, height: 1.3),
      titleLarge: font(19, title, height: 1.3),
      titleMedium: font(16, title, height: 1.35),
      titleSmall: font(14, title, height: 1.35),
      bodyLarge: font(16, body, height: 1.45),
      bodyMedium: font(14, body, height: 1.45),
      bodySmall: font(12, body, color: scheme.onSurfaceVariant, height: 1.4),
      labelLarge: font(14, label, height: 1.3),
      labelMedium: font(12, label, height: 1.3),
      labelSmall: font(11, label, height: 1.3),
    );
  }

  static ThemeData _build(ColorScheme scheme) {
    final text = _textTheme(scheme);
    final thinLine = BorderSide(color: scheme.outlineVariant);
    final isDark = scheme.brightness == Brightness.dark;
    final header = isDark ? AppColors.darkHeaderEnd : AppColors.navy;
    final shadow = isDark ? AppColors.shadowDark : AppColors.shadowLight;

    return ThemeData(
      colorScheme: scheme,
      extensions: [isDark ? AppTokens.dark : AppTokens.light],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      shadowColor: shadow,
      dividerColor: scheme.outlineVariant,
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: scheme.onSurface),
      // 5.2 Navy header (spec 025): a navy bar with rounded bottom corners, white centred title
      // and white icons, like the reference video. Hôm nay draws its own header over the sea.
      // Spec 027 (Settings, CreateHabit, FocusRun boards): a clear top bar over the page, with the
      // title centred in the page's text colour; screens put round glass buttons in it.
      appBarTheme: AppBarThemeData(
        backgroundColor: AppColors.transparent,
        foregroundColor: scheme.onSurface,
        iconTheme: IconThemeData(color: scheme.onSurface),
        actionsIconTheme: IconThemeData(color: scheme.onSurface),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: text.headlineSmall,
        toolbarTextStyle: text.bodyMedium,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
      ),
      // Thẻ trắng nổi nhẹ: viền rất mảnh, không đổ bóng Material.
      // Spec 027: Material cards look like the boards' glass cards (translucent surface, bright
      // hairline edge, 24 corners) without a blur, so long lists stay cheap.
      cardTheme: CardThemeData(
        color: isDark ? AppColors.darkGlass : AppColors.lightGlass,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardBorder,
          side: BorderSide(color: isDark ? AppColors.darkEdge : AppColors.lightEdge),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          textStyle: text.titleMedium,
        ),
      ),
      // A white pill with a hairline border and navy text (secondary actions in the reference).
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? scheme.secondary : scheme.primary,
          backgroundColor: scheme.surfaceContainer,
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          side: thinLine,
          textStyle: text.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.secondary, textStyle: text.labelLarge),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primary,
        checkmarkColor: scheme.onPrimary,
        side: thinLine,
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected) ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
      ),
      // Segmented control (as in the reference): a navy pill on a white track.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: scheme.surfaceContainer,
          foregroundColor: scheme.onSurfaceVariant,
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          side: thinLine,
          textStyle: text.labelLarge,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.secondary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.secondary,
        dividerColor: scheme.outlineVariant,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
      ),
      // 4.1 Bottom sheet, ô nhập, hộp thoại xác nhận của màn Thói quen.
      // Spec 026: opaque sheets (white / #0F1B30) with 32 top corners and a 40 × 5 handle.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.darkSheet : AppColors.lightSheet,
        modalBackgroundColor: isDark ? AppColors.darkSheet : AppColors.lightSheet,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        dragHandleSize: AppColors.sheetHandle,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      ),
      // Spec 027 (CreateHabit, Login boards): inputs are soft glass fields with 20 corners and a
      // hairline edge; solid so they read on the sky, on cards and on white sheets alike.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md - 2,
        ),
        labelStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        counterStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(color: scheme.error),
        border: OutlineInputBorder(borderRadius: AppRadius.inputBorder, borderSide: thinLine),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputBorder,
          borderSide: thinLine,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputBorder,
          borderSide: BorderSide(color: scheme.secondary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputBorder,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputBorder,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      // Switches (Settings, CreateHabit boards): the primary track with a white thumb when on.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.white : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.primary : scheme.outline,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.heroBorder),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: shadow,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardBorder, side: thinLine),
        labelTextStyle: WidgetStatePropertyAll(text.bodyMedium),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: header,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.onNavy),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardBorder),
      ),
      // 4.1 Nút tròn "+" nổi ở tab Thói quen: màu chính, bóng rất nhẹ.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        shape: const CircleBorder(),
      ),
      // Floating glass tab bar (spec 025): the selected tab sits in a navy pill with a white
      // icon and label.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: AppShell.tabBarHeight,
        // The navy pill is drawn by MainShell behind the whole tab (icon and label).
        indicatorColor: Colors.transparent,
        // Icons only (lead's request, 2026-11-29); labels stay for screen readers and tooltips.
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// 5.7 Guided tour (spec 022): blur and spotlight sizes.
class AppTour {
  AppTour._();

  static const double blurSigma = 6;
  static const double spotlightPadding = 8;
  static const double spotlightRadius = 20;
  static const double glowWidth = 3;
  static const double glowBlur = 18;
  static const double cardMaxWidth = 420;
  static const double mascotSize = 72;
}
