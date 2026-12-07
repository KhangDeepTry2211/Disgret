// 6.4 UI strings of the web's moments page (spec 038 phase 5). Words shared with the phone come
// from [AppStrings].

class WebMoments {
  WebMoments._();

  static const String title = 'Khoảnh khắc';
  static const String subtitle = 'Bạn bè đang học gì hôm nay.';
  static const String take = 'Chụp ảnh';
  static const String refresh = 'Làm mới';
  static const String signInFirst =
      'Khoảnh khắc dành cho tài khoản: đăng nhập để thêm bạn và gửi ảnh cho nhau. Các phần học '
      'khác không cần tài khoản.';
  static const String loading = 'Đang tải…';
  static const String search = 'Tìm bạn theo tên';
  static const String searchNothing = 'Không có bạn nào tên như vậy.';
  static const String people = 'Bạn bè';
  static const String noMomentToday = 'Hôm nay chưa đăng';
  static const String previous = 'Ảnh trước';
  static const String next = 'Ảnh sau';
  static const String startFocus = 'Bắt đầu Focus';
  static const String today = 'Hôm nay';
  static const String todayNothing = 'Chưa có ảnh nào từ bạn bè.';
  static const String todayNote =
      'Ảnh rời bảng tin sau 24 giờ. Chỉ người đăng thấy ai đã thả cảm xúc, không có số đếm công '
      'khai.';
  static const String mine = 'Ảnh của bạn';
  static const String mineNothing = 'Bạn chưa gửi ảnh nào.';
  static String postedAt(String time) => 'Đăng lúc $time';
  static const String expired = 'Đã rời bảng tin';
  static const String yourCode = 'Bạn bè thêm bạn bằng';
  static String options(String name) => 'Tuỳ chọn cho $name';
  static const String close = 'Đóng';
  static const String cancel = 'Huỷ';

  // Capture.
  static const String captureTitle = 'Chụp một khoảnh khắc';
  static const String captureLead = 'Một tấm ảnh bàn học là đủ. Không cần đẹp.';
  static const String openCamera = 'Mở camera';
  static const String pickFile = 'Chọn ảnh từ máy';
  static const String shutter = 'Chụp';
  static const String retake = 'Chọn ảnh khác';
  static const String cameraFailed = 'Camera đang bận hoặc không mở được. Bạn chọn ảnh từ máy nhé.';
  static const String cameraDenied =
      'Camera đang bị chặn: bấm biểu tượng cạnh địa chỉ trang, cho phép Camera, hoặc chọn ảnh từ máy.';
  static const String cameraMissing = 'Không tìm thấy camera. Bạn chọn ảnh từ máy nhé.';
  static const String stageReading = 'Đang đọc ảnh…';
  static const String stageShrinking = 'Đang thu nhỏ…';
  static const String stageCompressing = 'Đang nén…';
  static const String pictureUnreadable = 'Không đọc được tệp này. Hãy chọn một ảnh JPG hoặc PNG.';
  static const String pictureHeic =
      'Trình duyệt này không đọc được ảnh HEIC của iPhone. Hãy đổi sang JPG rồi chọn lại.';
  static const String pictureTooLarge = 'Tệp lớn hơn 40 MB. Hãy chọn ảnh nhỏ hơn.';
  static const String cameraStarting = 'Đang mở camera…';
  static const String sending = 'Đang gửi…';
  static const String captionLabel = 'Thêm vài chữ (không bắt buộc)';
  static const String labelFrom = 'Nhãn lấy từ phiên Focus đã lưu, không sửa được';
  static const String everyone = 'Tất cả bạn bè';
}
