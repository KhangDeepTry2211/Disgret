// 5.1 Words of the web's first run (spec 038 phase 8). The quiz questions and the shared lines come
// from motivation_quiz.dart and app_strings.dart.
class WebOnboardingStrings {
  WebOnboardingStrings._();

  static const List<String> stages = ['Chào', 'Mục tiêu', 'Động lực', 'Kế hoạch'];
  static String progress(int stage, String name) => 'Bước $stage/${stages.length}: $name';

  static const String skip = 'Bỏ qua';
  static const String skipLabel = 'Bỏ qua phần thiết lập';
  static const String close = 'Đóng';
  static const String back = 'Quay lại';
  static const String next = 'Tiếp tục';
  static const String later = 'Để sau';
  static const String finish = 'Vào Trang chủ';

  static const String welcomeBubble = 'Chào bạn! Mình là Dizzy.';
  static const String welcomeTitle = 'Mình giúp bạn bắt đầu học';
  static const String welcomeBody =
      'Vài câu ngắn, khoảng 2 phút, để gợi ý đúng việc cho bạn. Bỏ qua lúc nào cũng được, '
      'lần sau làm tiếp từ chỗ dừng.';
  static const String nameLabel = 'Tên gọi (không bắt buộc)';
  static const String nameHelp = 'Chỉ lưu trong trình duyệt này, để chào bạn.';
  static const String start = 'Bắt đầu';

  static const String goalBubble = 'Nhỏ thôi, miễn là làm được mỗi ngày.';
  static const String goalTitle = 'Bạn đang hướng tới điều gì?';
  static const String goalName = 'Mục tiêu';
  static const String goalNameHelp = 'Ví dụ: Qua môn Giải tích';
  static const String goalReason = 'Vì sao bạn muốn điều này?';
  static const String habit = 'Việc làm mỗi ngày';
  static const String habitHelp = 'Ví dụ: Làm 5 bài tập';
  static const String minutes = 'Mỗi ngày học bao lâu?';
  static String minutesChoice(int minutes) => '$minutes phút';
  static const String time = 'Học lúc';
  static String timeLabel(String time) => 'Học lúc $time, đổi giờ';
  static const String timeNote =
      'Giờ này xếp việc vào lịch. Trang web không gửi lời nhắc theo giờ.';
  static const String needGoal = 'Hãy ghi mục tiêu, lý do và việc mỗi ngày, hoặc chọn "Để sau".';

  static const String quizBubble = 'Không có câu trả lời sai đâu.';
  static String question(int number, int total) => 'Câu $number/$total';

  static const String reelBubble = 'Ngắn thôi, rồi mình học.';
  static const String reelNote =
      'Dùng cho video gợi ý động lực. Lựa chọn này dùng chung với app điện thoại.';

  static const String planBubble = 'Xong rồi! Bắt đầu nhẹ thôi nhé.';
  static const String planTitle = 'Kế hoạch đầu tiên của bạn';
  static const String planNone = 'Bạn chưa đặt việc nào. Thêm ở tab Kế hoạch khi sẵn sàng.';
  static String planLine(int minutes, String time) => '$minutes phút, hằng ngày, lúc $time';
  static String planMinutes(int minutes) => '$minutes phút';
  static String planGoal(String goal) => 'Cho mục tiêu: $goal';
  static const String planDays = '7 ngày tới';
  static const List<String> weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const String planWhy = 'Điều thúc đẩy bạn';
  static const String planWhyNone = 'Chưa chọn. Làm lại phần này trong Cài đặt khi muốn.';

  static const String card = 'Hoàn tất thiết lập để Dizzy gợi ý đúng động lực';
  static const String cardClose = 'Ẩn lời nhắc này';

  static const String settingsTitle = 'Thiết lập ban đầu';
  static const String settingsResume = 'Bạn chưa làm xong. Câu trả lời được giữ trong trình duyệt.';
  static const String settingsDone = 'Đổi tên gọi, câu trả lời động lực và độ dài video.';
  static const String continueSetup = 'Làm tiếp';
  static const String redoSetup = 'Làm lại';
  static String settingsReasons(String reasons) => 'Điều thúc đẩy bạn: $reasons';
}
