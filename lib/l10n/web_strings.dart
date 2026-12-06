// 5.4 Vietnamese strings of the web app (spec 038). Kept in its own file so the mobile strings
// file does not grow; the rule is the same as ADR-0005: no UI text inside widgets.
class WebStrings {
  WebStrings._();

  static const String appName = 'DisGret';

  // Navigation
  static const String navLabel = 'Điều hướng chính';
  static const String tabToday = 'Trang chủ';
  static const String tabFocus = 'Focus';
  static const String tabPlan = 'Kế hoạch';
  static const String tabStats = 'Thống kê';
  static const String tabFriends = 'Bạn bè';

  // Rail
  static const String settings = 'Cài đặt';
  static const String defaultName = 'Bạn';
  static String streakDays(int days) => 'Chuỗi $days ngày';
  static String pearls(int count) => 'Ngọc trai: $count, mở cửa hàng';
  static const String themeToDark = 'Chuyển sang giao diện tối';
  static const String themeToLight = 'Chuyển sang giao diện sáng';
  static const String profile = 'Trang cá nhân';

  // Placeholders of phase 1
  static const String comingTitle = 'Đang được xây dựng';
  static const String comingBody = 'Màn hình này sẽ có ở giai đoạn sau của phiên bản web.';
  static const String shopTitle = 'Cửa hàng';
  static const String settingsTitle = 'Cài đặt';
  static const String loading = 'Đang tải';

  // Dizzy
  static String dizzyLabel(String state) => 'Dizzy, cá đèn lồng, đang $state';

  // Board "Dizzy có 7 biểu cảm" (WebExpr)
  static const String exprTitle = 'Dizzy có 7 biểu cảm';
  static const String exprIntro =
      'Mỗi biểu cảm gắn với một lúc cụ thể và luôn cử động nhẹ để Dizzy trông còn sống.';
  static const Map<String, String> exprWhen = {
    'calm': 'Khi bạn đang học yên ổn, trên màn hình Focus.',
    'surprised': 'Lúc bạn vừa rời tab, dưới 1 phút.',
    'annoyed': 'Khi bạn rời tab từ 1 đến 5 phút.',
    'angry': 'Khi bạn rời tab trên 5 phút. Rung nhẹ và bốc hơi.',
    'sad': 'Khi bạn bỏ dở cả phiên Focus.',
    'cheer': 'Khi bạn quay lại học hoặc xong một việc.',
    'sleep': 'Khi bạn chưa mở app hôm nay.',
  };
  static const String motionTitle = 'Cách Dizzy cử động';
  static const List<(String, String)> motionRules = [
    ('Nổi lên xuống', ' nhẹ nhàng khi nghỉ ngơi.'),
    ('Đèn lồng đung đưa', ' và sáng nhấp nháy.'),
    ('Vẫy đuôi', ' nhanh hơn khi giận.'),
    ('Chớp mắt', ' vài giây một lần.'),
    ('Xuất hiện', ' bật lên từ dưới, hơi nảy.'),
    ('Tôn trọng người dùng', ' tắt hết chuyển động nếu họ bật giảm chuyển động.'),
  ];
}
