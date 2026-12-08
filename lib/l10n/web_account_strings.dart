// 6.3 UI strings of the web's account, sign-up and settings pages (spec 038 phase 4, T036). Words
// that are the same as on the phone come from [AppStrings].

class WebAccount {
  WebAccount._();

  // Account card.
  static const String notConfigured =
      'Bản web này chưa bật tài khoản. Mọi thứ bạn làm được lưu trên trình duyệt này.';
  static const String starting = 'Đang kết nối tài khoản…';
  static const String failed =
      'Chưa kết nối được tới tài khoản. Bạn vẫn học bình thường, dữ liệu lưu trên trình duyệt này.';
  static const String retry = 'Thử lại';
  static const String guestIntro =
      'Đăng nhập để giữ thói quen và lịch sử học giữa trình duyệt và điện thoại. Không đăng nhập '
      'vẫn dùng được mọi phần học.';
  static String signedInAs(String email) => 'Đang đăng nhập: $email';
  static String pendingChanges(int count) => 'Còn $count thay đổi chưa đồng bộ.';
  static const String signOutTitle = 'Đăng xuất?';
  static const String signOutBody =
      'Dữ liệu của tài khoản sẽ được xoá khỏi trình duyệt này. Trên tài khoản vẫn còn.';
  static String signOutLosing(int count) =>
      'Còn $count thay đổi chưa đồng bộ, đăng xuất bây giờ là mất chúng.';
  static const String cancel = 'Huỷ';
  static const String deleteTitle = 'Xoá tài khoản?';
  static const String deleteLocal = 'Xoá cả dữ liệu trên trình duyệt này';
  static const String deletePassword = 'Nhập mật khẩu để xác nhận';
  static const String deleteConfirm = 'Xoá vĩnh viễn';

  // Sign-in and sign-up.
  static const String signInTitle = 'Đăng nhập';
  static const String signUpTitle = 'Tạo tài khoản';
  static const String createdTitle = 'Đã tạo tài khoản';
  static const String resetNeedsEmail = 'Nhập email rồi bấm lại "Quên mật khẩu?".';
  static const String ageQuestion = 'Tài khoản trên web dành cho người từ 13 tuổi trở lên.';
  static const String ageYes = 'Tôi đủ 13 tuổi, tiếp tục';
  static const String ageNo = 'Tôi chưa đủ 13 tuổi';
  static const String underTitle = 'Chưa tạo tài khoản';
  static const String underBody =
      'Tài khoản trên web dành cho người từ 13 tuổi trở lên. Không có gì được lưu. Các phần học '
      'của DisGret vẫn dùng bình thường.';
  static const String toToday = 'Về Trang chủ';
  static const String parent = 'Nếu bạn dưới 16 tuổi, hãy hỏi ý kiến bố mẹ trước.';
  static const String privacyLeaves =
      'Email; mục tiêu, thói quen, lịch sử ghi nhận và phiên học; kết quả quiz động lực và độ dài '
      'reel ưa thích; số phút học mỗi ngày bạn đặt; nơi học; đã xem màn giới thiệu và cấp thành '
      'tích đã chúc mừng; lựa chọn trong Góc của Gret.';
  static const String privacyStaysTitle = 'Những gì chỉ ở trên trình duyệt này';
  static const String privacyStays =
      'Tên gọi, nhật ký rời Focus, lịch sử xem reel, mục tiêu học kỳ, cột mốc và ảnh cột mốc, '
      'giao diện bạn chọn.';

  // Share profile (ADR-0019).
  static const String profileTitle = 'Hồ sơ chia sẻ';
  static const String profileIntro =
      'Tên bạn bè nhìn thấy, tên người dùng và Gret đang mặc. Dùng cho Bạn bè trên điện thoại, và '
      'trên web khi phần này mở. Không tạo cũng được.';
  static const String profileCreate = 'Tạo hồ sơ chia sẻ';
  static const String profileConfirm = 'Bấm "Tạo hồ sơ" là bạn xác nhận mình đủ 13 tuổi trở lên.';
  static const String profileSubmit = 'Tạo hồ sơ';
  static const String profileSkip = 'Để sau';
  static const String profileLoading = 'Đang tải hồ sơ…';
  static const String profileFailed = 'Chưa tải được hồ sơ. Kiểm tra mạng rồi thử lại.';
  static const String profileSaveFailed = 'Chưa lưu được. Kiểm tra mạng rồi thử lại.';
  static const String profileSaved = 'Đã lưu tên chia sẻ.';
  static const String saveName = 'Lưu tên';
  static String handle(String username) => 'Tên người dùng: $username';
  static String inviteCode(String code) => 'Mã mời: $code';
  static const String underProfile =
      'Hồ sơ chia sẻ dành cho người từ 13 tuổi trở lên. Không có gì được lưu.';

  // Settings.
  static const String nameTitle = 'Tên gọi';
  static const String nameHelp = 'Chỉ lưu trên trình duyệt này, dùng để chào bạn.';
  static const String nameField = 'Tên gọi của bạn';
  static const String nameSaved = 'Đã lưu tên gọi.';
  static const String minutesTitle = 'Mục tiêu mỗi ngày';
  static const String minutesField = 'Số phút mỗi ngày';
  static const String minutesHelp = 'Đường mục tiêu trong Sổ theo dõi. Từ 1 đến 1440 phút.';
  static const String minutesInvalid = 'Nhập số phút từ 1 đến 1440.';
  static const String minutesSaved = 'Đã lưu mục tiêu.';
  static const String saveMinutes = 'Lưu mục tiêu';
  static const String lookTitle = 'Giao diện và chuyển động';
  static const String themeLabel = 'Giao diện';
  static const List<String> themes = ['Theo máy', 'Sáng', 'Tối'];
  static const String reduceMotion = 'Giảm chuyển động';
  static const String reduceMotionHelp = 'Dizzy đứng yên, không có hiệu ứng mở và đóng.';
  static const String overlay = 'Dizzy hiện khi bạn quay lại';
  static const String overlayHelp = 'Sau hơn 20 giây rời đi. Thời gian rời vẫn được ghi.';
  static const String blur = 'Tính cả khi chuyển sang cửa sổ khác';
  static const String blurHelp = 'Tắt nếu bạn hay đọc tài liệu ở cửa sổ bên cạnh trong lúc học.';
}
