// 5.1 Chuỗi giao diện.
// Vietnamese UI strings for new or modified screens (ADR-0005). Untouched screens keep their
// strings inline until they are edited.

/// Vietnamese UI strings. Interpolated text uses small functions.
class AppStrings {
  AppStrings._();

  // ---------- Common ----------
  static const String appName = 'DisGret';

  // ---------- Hôm nay, Farmly style (spec 017) ----------
  static const String shortcuts = 'Lối tắt';

  // ---------- Hold to start (spec 018) ----------
  static const String holdReady = 'Sẵn sàng chưa?';
  static const String holdToStartHint = 'Giữ nút để bắt đầu';
  static const String holdLonger = 'Giữ lâu hơn một chút nhé';
  static const String holdTop = 'Giữ để';
  static const String holdMore = 'Học thêm';
  static const List<String> holdLines = ['Gret đang khởi động…', 'Hít một hơi…', 'Vào biển!'];
  static const String holdSemantics = 'Giữ nút để bắt đầu học. Chạm hai lần để bắt đầu ngay.';
  static const String shortcutMap = 'Bản đồ';
  static const String shortcutCorner = 'Góc Gret';
  static const String shortcutReminders = 'Nhắc giờ';
  static const String shortcutProgress = 'Tiến độ';
  static const String todayTasks = 'Thói quen hôm nay';

  // 5.1 Hôm nay, spec 027 (Main board): three stat cards and the blue progress card.
  static const String statStreak = 'Chuỗi liên tục';
  static const String statFocus = 'Tập trung';
  static const String statAway = 'Xao nhãng';
  static const String unitDays = 'ngày';
  static const String unitMinutes = 'phút';
  static const String unitTimes = 'lần';
  static String statSemantics(String label, int value, String unit) => '$label: $value $unit';
  static const String todayProgress = 'Tiến độ hôm nay';
  static const String planRingCaption = 'Phiên tập trung';
  static const String summaryLeftApp = 'Rời app';

  // 4.2 Habit cards (spec 027, Habits board).
  static String habitStreak(int days) => 'Chuỗi $days ngày';
  static String habitRateWeeks(int percent, int weeks) => '$percent% · $weeks tuần gần nhất';
  static String todayLeft(int left) => 'Còn $left thói quen';
  static const String nextLabel = 'Tiếp theo:';
  static String todayTasksDone(int done, int total) => '$done/$total đã xong';
  static String todayTaskLine(String habit, int minutes) => '$habit · $minutes phút';

  // ---------- Hôm nay, navy layout (spec 025) ----------
  static const String todayHeroTitle = 'Hôm nay học gì?';
  static const String fieldHabit = 'Học gì';
  static const String fieldDuration = 'Bao lâu';
  static const String fieldGoal = 'Mục tiêu';
  static const String fieldPlaceSea = 'ở biển của Gret';
  static const String seeAll = 'Xem tất cả';
  static const String weekTitle = 'Tuần này';
  static const String calendarLink = 'Lịch';
  static const List<String> _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  /// After the minutes on the Hôm nay header, for example " · T7, 29/11".
  static String headerDay(DateTime day) =>
      ' · ${_weekdays[day.weekday - 1]}, ${day.day}/${day.month}';
  static const String segmentSea = 'Học ở biển';
  static const String segmentCafe = 'Học ở quán';
  static const String ticketMinutes = 'THỜI LƯỢNG';
  static const String ticketPerDay = 'phút / ngày';
  static const String ticketToday = 'HÔM NAY';
  static const String ticketTime = 'GIỜ HỌC';
  static const String ticketStatus = 'TRẠNG THÁI';
  static const String ticketAnyTime = 'Tuỳ bạn';
  static const String ticketDone = 'Đã xong';
  static const String ticketTodo = 'Chưa làm';

  /// Launch screen under "DisGret" while the app opens (spec 011).
  static const String launchLine = 'Đang chuẩn bị biển…';

  /// 5.3 Launch screen tagline (spec 027, Splash board).
  static const String launchTagline = 'Chỉ cần bắt đầu thôi.';
  static const String settings = 'Cài đặt';
  static const String close = 'Đóng';
  static const String save = 'Lưu';
  static const String back = 'Quay lại';
  static const String cancel = 'Hủy';
  static const String backToToday = 'Về Hôm nay';

  // ---------- Tabs (5.1) ----------
  static const String tabToday = 'Hôm nay';
  static const String tabHabits = 'Thói quen';
  static const String tabProgress = 'Tiến độ';

  /// 5.2 Skeleton (spec 026): what screen readers hear while a placeholder shows.
  static const String loading = 'Đang tải';

  // ---------- Hôm nay ----------
  static const String todayGoalLabel = 'Mục tiêu hôm nay';
  static const String nextHabitLabel = 'Học tiếp';
  static const String start = 'Bắt đầu';
  static const String changePlan = 'Đổi thói quen hoặc thời lượng';
  static const String noHabitTitle = 'Chưa có thói quen nào';
  static const String noHabitMessage = 'Thêm một thói quen để biết hôm nay cần học gì.';
  static const String addHabit = 'Thêm thói quen';
  static const String allDoneTitle = 'Hôm nay bạn đã xong hết!';
  static const String allDoneMessage = 'Muốn học thêm thì vẫn có thể bắt đầu một phiên nữa.';
  static const String restDayTitle = 'Hôm nay là ngày nghỉ theo lịch';
  static const String restDayMessage = 'Nghỉ cũng được. Muốn học thì vẫn có thể bắt đầu một phiên.';
  static const String extraSession = 'Học thêm một phiên';
  static String identity(String identity) => 'Tôi là người $identity';
  static String minutes(int n) => '$n phút';
  static String demoHint(int seconds) => 'Chế độ demo: 1 phút chỉ dài $seconds giây';

  // ---------- 5.1 Tên gọi (spec 007) ----------
  static const String nameQuestion = 'Bạn muốn Gret gọi bạn là gì?';
  static const String nameLabel = 'Tên gọi';
  static const String nameHint = 'Biệt danh cũng được, để trống cũng không sao';
  static const String nameNotSet = 'Chưa đặt';
  static const String namePrivacy = 'Chỉ lưu trên máy này, để Gret chào bạn.';

  // 5.1 Daily minutes goal (spec 038).
  static const String dailyMinutesLabel = 'Số phút mỗi ngày';
  static const String dailyMinutesHelp = 'Đường mục tiêu trong thống kê.';
  static const String dailyMinutesInvalid = 'Nhập số phút từ 1 đến 1440';
  static String dailyMinutesValue(int minutes) => '$minutes phút';
  static String dailyMinutesDefault(int minutes) => '$minutes phút (mặc định)';
  static String dailyMinutesGoalLine(int minutes) => 'Mục tiêu $minutes phút mỗi ngày';

  // ---------- 5.7 Hướng dẫn lần đầu (spec 022) ----------
  static const String tourSkip = 'Bỏ qua';
  static const String tourNext = 'Tiếp nhé';
  static const String tourBack = 'Lùi lại';
  static const String tourDone = 'Bắt đầu thôi!';
  static String tourProgress(int step, int total) => '$step/$total';
  static const String tourReplay = 'Xem lại hướng dẫn';
  static const String tourReplaySubtitle = 'Gret chỉ lại từng phần của màn Hôm nay';
  static const String tourSeaTitle = 'Đây là biển của bạn 🌊';
  static const String tourSeaBody =
      'Mỗi phút bạn học, nước lại trong hơn và cá bơi về đông vui. Lướt mạng xã hội lâu là biển '
      'đục đi đó!';
  static const String tourClarityTitle = 'Độ trong và chuỗi ngày';
  static const String tourClarityBody =
      'Hai thẻ này cho biết biển trong cỡ nào và bạn đã giữ thói quen bao nhiêu ngày liền.';
  static const String tourTasksTitle = 'Việc hôm nay ✅';
  static const String tourTasksBody =
      'Các thói quen cần làm hôm nay nằm ở đây. Làm xong thì chạm vào vòng tròn để đánh dấu.';
  static const String tourShortcutsTitle = 'Lối tắt nhanh 🧭';
  static const String tourShortcutsBody =
      'Góc của Gret, bản đồ biển… Ngọc trai kiếm được khi học dùng để sắm đồ và trang trí nhà Gret.';
  static const String tourStartTitle = 'Giữ để bắt đầu học 💪';
  static const String tourStartBody =
      'Giữ nút này một chút như nổ máy xe. Gret cho bạn xem vài reel tiếp lửa ngắn rồi vào phiên '
      'học. Lỡ mở TikTok giữa chừng, Gret sẽ nhắc bạn quay lại.';
  static const String tourHabitsTitle = 'Thói quen và giờ nhắc ⏰';
  static const String tourHabitsBody =
      'Đặt mục tiêu, thêm thói quen và hẹn giờ học. Tới giờ Gret sẽ nhắc bạn.';
  static const String tourProgressTitle = 'Tiến độ 📈';
  static const String tourProgressBody =
      'Xem chuỗi ngày, báo cáo theo tuần, tháng và thống kê các phiên học của bạn.';
  static const String tourSettingsTitle = 'Cài đặt ⚙️';
  static const String tourSettingsBody =
      'Đổi tên gọi, làm lại quiz, chọn app cần nhắc và xem lại hướng dẫn này bất cứ lúc nào.';

  // ---------- 6.3 Tài khoản và đồng bộ (spec 016) ----------
  static const String accountTitle = 'Tài khoản';
  static const String accountGuestSubtitle = 'Chưa đăng nhập — dữ liệu chỉ lưu trên máy này';
  static const String accountHaveAccount = 'Đã có tài khoản? Đăng nhập';
  static const String accountSignIn = 'Đăng nhập';

  // 6.3 Login and Register boards (spec 027): the heading and lead line over the form.
  static const String accountWelcomeBack = 'Chào mừng quay lại';
  static const String accountSignInLead = 'Đăng nhập để đồng bộ việc học trên nhiều thiết bị.';
  static const String accountSignUpLead = 'Lưu việc học của bạn để dùng trên thiết bị khác.';
  static const String accountSignUp = 'Tạo tài khoản';
  static const String accountNoAccountYet = 'Chưa có tài khoản? Tạo tài khoản';
  static const String accountEmail = 'Email';
  static const String accountPassword = 'Mật khẩu';
  static const String accountShowPassword = 'Hiện mật khẩu';
  static const String accountHidePassword = 'Ẩn mật khẩu';
  static const String accountForgotPassword = 'Quên mật khẩu?';
  static const String accountSendReset = 'Gửi link đặt lại';
  static const String accountResetSent =
      'Nếu email này có tài khoản, DisGret đã gửi link đặt lại mật khẩu';
  static const String accountCreated = 'Đã tạo tài khoản';
  static const String accountSignedIn = 'Đã đăng nhập';
  static const String accountSyncNow = 'Đồng bộ ngay';
  static const String accountSignOut = 'Đăng xuất';
  static const String accountSignOutDuringSession = 'Kết thúc phiên học trước khi đăng xuất';
  static const String accountDelete = 'Xoá tài khoản';
  static const String accountDeleteNeedsNetwork = 'Cần có mạng để xoá tài khoản';
  static const String accountGuestIntro =
      'Đăng nhập để giữ thói quen và lịch sử học khi đổi điện thoại. Không đăng nhập vẫn dùng '
      'được mọi tính năng.';
  static String accountSyncedAt(String time) => 'Đã đồng bộ lúc $time';
  static const String accountSyncing = 'Đang đồng bộ…';
  static const String accountNotSynced = 'Chưa đồng bộ — sẽ tự đồng bộ khi có mạng';
  static const String accountSignInAgain = 'Hãy đăng nhập lại';
  static const String accountGone = 'Tài khoản đã bị xoá. Dữ liệu vẫn còn trên máy này.';

  // Sign-in errors (research.md R10).
  static const String accountEmailInUse = 'Email này đã có tài khoản. Đăng nhập?';
  static const String accountWrongCredentials = 'Email hoặc mật khẩu không đúng';
  static const String accountInvalidEmail = 'Email không hợp lệ';
  static const String accountWeakPassword = 'Mật khẩu cần ít nhất 8 ký tự';
  static const String accountTooManyRequests =
      'Bạn thử quá nhiều lần. Hãy đợi vài phút rồi thử lại.';
  static const String accountNoNetwork = 'Không có mạng. Thử lại sau.';
  static const String accountGenericError = 'Đã có lỗi. Thử lại sau.';

  // Privacy notice before sign-up (spec FR-005, contracts/account-ui.md).
  static const String privacyTitle = 'Trước khi tạo tài khoản';
  static const String privacyLeavesTitle = 'Những gì được lưu lên tài khoản';
  static const String privacyLeaves =
      'Email; mục tiêu, thói quen, lịch sử ghi nhận và phiên học; kết quả quiz động lực và độ '
      'dài reel ưa thích; số phút học mỗi ngày bạn đặt; đã xem màn giới thiệu và cấp thành tích '
      'đã chúc mừng; lựa chọn trong Góc của Gret; nơi học.';
  static const String privacyFriendsTitle = 'Chỉ khi bạn bật Bạn bè';
  static const String privacyFriends =
      'Tên chia sẻ, tên người dùng, mã mời, Gret đang mặc, danh sách bạn bè và chặn, ảnh bạn '
      'chọn gửi kèm chú thích, cảm xúc, cột mốc bạn chọn công khai hoặc nhờ xác nhận, báo cáo. '
      'Chỉ bạn bè bạn chọn xem được ảnh, trong 24 giờ. Nhóm làm app xem được báo cáo.';
  static const String privacyWhereTitle = 'Lưu ở đâu';
  static const String privacyWhere = 'Máy chủ Google Firebase ở Singapore.';
  static const String privacyStaysTitle = 'Những gì chỉ ở trên máy này';
  static const String privacyStays =
      'Tên gọi, danh sách app cần nhắc, lịch sử xem reel và Reset break, quyền của điện thoại.';
  static const String privacyNoTracking =
      'DisGret không có quảng cáo, không theo dõi bạn và không bán hay đưa dữ liệu cho bên '
      'khác.';
  static const String privacyDelete =
      '"Xoá tài khoản" trong Cài đặt xoá vĩnh viễn mọi dữ liệu lưu online của bạn, kể cả các '
      'báo cáo bạn đã gửi. Riêng báo cáo người khác gửi về bạn được giữ lại (mã tài khoản và '
      'lý do, không có ảnh).';
  static const String privacyUnder16 =
      'Nếu bạn dưới 16 tuổi, hãy hỏi ý kiến bố mẹ trước khi tạo tài khoản.';
  static const String privacyAgree = 'Tôi đã đọc và đồng ý';
  static const String privacyLater = 'Để sau';

  // 6.4 Bạn bè (spec 034, ADR-0019).
  static const String tabFriends = 'Bạn bè';
  static const String friendsTitle = 'Bạn bè';
  static const String friendsAdd = 'Thêm bạn';
  static const String friendsCamera = 'Gửi ảnh cho bạn bè';
  static const String friendsMe = 'Bạn';
  static String friendsOpenProfile(String name) => 'Hồ sơ của $name';
  static const String friendsOffline = 'Cần kết nối mạng để xem Bạn bè.';
  static const String friendsDenied =
      'Bạn bè chưa sẵn sàng trên máy chủ. Đây không phải lỗi mạng của bạn, hãy thử lại sau.';
  static const String friendsSignInAgain = 'Phiên đăng nhập đã hết. Đăng nhập lại để xem Bạn bè.';
  static const String friendsRetry = 'Thử lại';
  static const String friendsFailed = 'Chưa làm được. Kiểm tra mạng rồi thử lại.';

  // Consent (spec 034 FR-002).
  static const String consentTitle = 'Trước khi bật Bạn bè';
  static const String consentWhoTitle = 'Ai thấy được';
  static const String consentWho =
      'Chỉ bạn bè đã chấp nhận hai chiều, và chỉ ảnh bạn chọn gửi cho họ. Không có tìm kiếm công '
      'khai, không gợi ý người lạ, không số lượt thích.';
  static const String consentKeepTitle = 'Giữ bao lâu';
  static const String consentKeep =
      'Ảnh biến khỏi bảng tin sau 24 giờ. Ảnh được xoá khỏi máy chủ khi bạn mở app sau đó; nếu '
      'bạn không mở app, ảnh còn nằm trên máy chủ (bạn bè không xem được). Bản sao ảnh của bạn '
      'ở lại trên máy này.';
  static const String consentDeleteTitle = 'Xoá thế nào';
  static const String consentDelete =
      'Bạn xoá được từng ảnh bất cứ lúc nào. "Xoá tài khoản" xoá toàn bộ dữ liệu Bạn bè, kể cả '
      'các báo cáo bạn đã gửi; riêng báo cáo người khác gửi về bạn được giữ lại (không có ảnh).';
  static const String consentData =
      'Lưu trên Google Firebase ở Singapore: tên chia sẻ, tên người dùng, mã mời, Gret đang mặc, '
      'danh sách bạn bè và chặn, ảnh và chú thích, cảm xúc, cột mốc bạn chọn, báo cáo. Nhóm làm '
      'app xem được báo cáo.';
  static const String consentShareName = 'Tên chia sẻ';
  static const String consentShareNameHint = 'Bạn bè sẽ thấy tên này.';
  static const String consentUsername = 'Tên người dùng';
  static const String consentUsernameHint = '3–20 ký tự: a–z, số, dấu chấm hoặc gạch dưới.';
  static const String consentBadName = 'Nhập tên chia sẻ, tối đa 30 ký tự.';
  static const String consentBadUsername = 'Tên người dùng chưa đúng quy tắc.';
  static const String consentTaken = 'Tên người dùng này đã có người dùng.';
  static const String consentAccept = 'Tôi đủ 13 tuổi, bật Bạn bè';
  static const String consentUnder = 'Tôi chưa đủ 13 tuổi';
  static const String consentUnderMessage =
      'Bạn bè dành cho người từ 13 tuổi trở lên nên chưa mở cho bạn. Không có gì được lưu. Các '
      'phần khác của DisGret vẫn dùng bình thường.';
  static const String consentConfirm = 'Bấm nút bên dưới là bạn xác nhận mình đủ 13 tuổi trở lên.';
  static const String consentParent = 'Nếu bạn dưới 16 tuổi, hãy hỏi ý kiến bố mẹ trước khi bật.';

  // Feed.
  static String friendsAgo(Duration age) => age.inMinutes < 1
      ? 'vừa xong'
      : age.inMinutes < 60
      ? '${age.inMinutes} phút trước'
      : '${age.inHours} giờ trước';
  static String photoOf(String name) => 'Ảnh của $name';
  static const String photoLoadFailed = 'Chưa tải được ảnh';
  static const String photoOptions = 'Tuỳ chọn cho ảnh';
  static const String reactionFire = 'Cháy quá';
  static const String reactionCheer = 'Cổ vũ';
  static const String reactionGreat = 'Giỏi';
  static String reactionPrivate(String name) =>
      'Chỉ $name thấy bạn đã thả gì. Không có số đếm công khai.';
  static String feedEnd(int count, {required bool more}) => count == 0
      ? 'Hôm nay bạn bè chưa đăng ảnh nào'
      : 'Hôm nay bạn bè đăng ${more ? 'hơn ' : ''}$count ảnh';
  static const String feedEndHint = 'Bạn đã xem hết. Quay lại học thôi.';
  static const String feedRefused = 'Chưa tải được ảnh';
  static const String feedRefusedHint =
      'Kiểm tra ngày giờ trên máy đã đúng chưa, rồi kéo xuống để tải lại.';
  static const String feedNoFriends = 'Chưa có bạn bè';
  static const String feedNoFriendsHint =
      'Thêm bạn bằng tên người dùng hoặc mã mời mà bạn ấy đưa cho bạn.';
  static const String feedWaiting = 'Bạn có lời mời đang chờ';
  static const String feedWaitingOpen = 'Xem';

  // Labels (FR-006).
  static String labelSession(int minutes) => 'Vừa học $minutes phút';
  static String labelMilestone(String category) => 'Vừa đạt một cột mốc $category';
  static const String labelCategoryStudy = 'học tập';
  static const String labelCategoryHealth = 'sức khoẻ';
  static const String labelCategoryWork = 'công việc';
  static const String labelCategoryPersonal = 'cá nhân';

  // Posting (US3).
  static const String postTitle = 'Gửi cho bạn bè';
  static const String postTake = 'Chụp ảnh';
  static const String postPick = 'Chọn từ thư viện';
  static const String postChange = 'Đổi ảnh';
  static const String postPreview = 'Ảnh sẽ gửi';
  static const String postCameraFailed = 'Không mở được camera. Bạn vẫn chọn được ảnh từ thư viện.';
  static const String postPickFailed = 'Không mở được ảnh này. Hãy chọn ảnh khác.';
  static const String postLabel = 'Nhãn hoạt động (app tự tạo, không sửa được)';
  static const String postNoLabelTitle = 'Chưa có gì để khoe';
  static const String postNoLabel =
      'Ảnh cần nhãn từ việc thật: một phiên Focus từ 5 phút vừa kết thúc trong 60 phút, hoặc một '
      'cột mốc bạn đạt hôm nay.';
  static const String postCaption = 'Thêm lời nhắn cho bạn bè…';
  static const String postTo = 'Gửi cho';
  static const String postEveryone = 'Tất cả';
  static const String postFootnote =
      'Ảnh biến mất khỏi bảng tin sau 24 giờ và chỉ còn trong hồ sơ của bạn.';
  static const String postDocumentWarning =
      'Kiểm tra lại ảnh: đừng để lộ bảng điểm, thẻ sinh viên hay giấy tờ có thông tin cá nhân.';
  static const String postSend = 'Gửi';
  static const String postSent = 'Đã gửi cho bạn bè';
  static const String postFailed = 'Chưa gửi được. Kiểm tra mạng và giờ trên máy rồi bấm Gửi lại.';
  static const String postNeedRecipient = 'Chọn ít nhất một người bạn.';
  static const String postDailyLimit = 'Bạn đã gửi đủ 10 ảnh hôm nay.';
  static const String postBadPicture = 'Không đọc được ảnh này. Hãy chọn ảnh khác.';
  static const String postNeedFriends = 'Bạn cần có ít nhất một người bạn để gửi ảnh.';
  static const String postNeedJoin = 'Bật Bạn bè trước khi gửi ảnh.';
  static const String postOpenFriends = 'Mở Bạn bè';
  static const String showOff = 'Khoe khoảnh khắc';
  static const String showOffMilestone = 'Khoe với bạn bè';
  static const String keepPrivate = 'Giữ riêng tư';
  static const String milestonePhotoUnsent =
      'Chỉ hiện với bạn bè nếu bạn bấm Gửi. Ảnh vẫn ở trên máy này.';

  // Managing people (US2, US6).
  static const String manageTitle = 'Quản lý bạn bè';
  static const String manageMyCode = 'Mã mời của bạn';
  static const String manageCopy = 'Sao chép mã mời';
  static const String manageCopied = 'Đã sao chép mã mời';
  static const String manageAddLabel = 'Tên người dùng hoặc mã mời';
  static const String manageSend = 'Gửi lời mời';
  static const String addSent = 'Đã gửi lời mời. Chờ bạn ấy chấp nhận.';
  static const String addAccepted = 'Hai bạn đã là bạn bè.';
  static const String addNotFound = 'Không tìm thấy. Cần đúng toàn bộ tên người dùng hoặc mã mời.';
  static const String addSelf = 'Đây là tài khoản của bạn.';
  static const String addAlreadyFriends = 'Hai bạn đã là bạn bè rồi.';
  static const String addAlreadySent = 'Bạn đã gửi lời mời cho người này.';
  static const String addBlocked = 'Bạn đang chặn người này. Bỏ chặn trước nếu muốn kết bạn.';
  static const String addFull = 'Bạn đã đủ 30 người bạn.';
  static const String addRefused = 'Không gửi được lời mời cho người này.';
  static const String manageIncoming = 'Lời mời kết bạn';
  static const String manageConfirm = 'Nhờ bạn xác nhận';
  static const String manageOutgoing = 'Đang chờ chấp nhận';
  static const String manageFriends = 'Danh sách bạn bè';
  static const String manageBlocked = 'Đã chặn';
  static const String manageNoFriends = 'Chưa có ai.';
  static const String accept = 'Chấp nhận';
  static const String decline = 'Từ chối';
  static const String cancelRequest = 'Huỷ lời mời';
  static const String confirmMilestone = 'Xác nhận';
  static String confirmAsks(String name) => '$name nhờ bạn xác nhận một cột mốc';
  static const String removeFriend = 'Huỷ kết bạn';
  static String removeFriendMessage(String name) =>
      'Bạn và $name sẽ không xem được ảnh và hồ sơ của nhau nữa.';
  static const String block = 'Chặn';
  static String blockTitle(String name) => 'Chặn $name?';
  static const String blockMessage =
      'Hai bên không thấy nhau nữa và người này không gửi được lời mời cho bạn.';
  static const String unblock = 'Bỏ chặn';
  static const String unblockNote = 'Bỏ chặn không khôi phục tình bạn. Hai bạn cần kết bạn lại.';
  static const String unknownPerson = 'Người dùng';
  static String personOptions(String name) => 'Tuỳ chọn cho $name';

  // Reporting (FR-012).
  static const String report = 'Báo cáo';
  static const String reportTitle = 'Báo cáo cho nhóm làm app';
  static const String reportPhotoHint = 'Ảnh này sẽ ẩn ngay với bạn.';
  static const String reportPersonHint = 'Mọi nội dung của người này sẽ ẩn ngay với bạn.';
  static const String reportBadPhoto = 'Ảnh không phù hợp';
  static const String reportBullying = 'Bắt nạt hoặc quấy rối';
  static const String reportPrivate = 'Lộ thông tin riêng tư';
  static const String reportOther = 'Lý do khác';
  static const String reportAlsoBlock = 'Chặn luôn người này';
  static const String reportSend = 'Gửi báo cáo';
  static const String reportDone = 'Đã báo cáo và ẩn khỏi màn hình của bạn';

  // Profiles (US5).
  static const String profileTitle = 'Hồ sơ';
  static String profileHandle(String username) => '@$username';
  static String profileWeeks(int weeks) => 'Tham gia $weeks tuần';
  static const String profileStreak = 'Chuỗi';
  static const String profilePearls = 'Ngọc trai';
  static const String profileMilestones = 'Cột mốc';
  static const String profileMoments = 'Khoảnh khắc';
  static const String profileOnlyYou = 'Chuỗi, ngọc trai và số tuần chỉ mình bạn thấy.';
  static const String profileNoMoments = 'Chưa có khoảnh khắc nào.';
  static const String profileNoMilestones = 'Chưa có cột mốc nào đạt được.';
  static const String profileNoShared = 'Bạn ấy chưa chia sẻ cột mốc nào.';
  static const String profileShow = 'Cho bạn bè xem';
  static const String profileGone = 'Không xem được hồ sơ này.';
  static const String momentReactions = 'Ai đã thả cảm xúc';
  static const String momentNoReactions = 'Chưa có ai thả cảm xúc.';
  static const String momentExpired = 'Ảnh đã hết hạn.';
  static const String momentDelete = 'Xoá ảnh';
  static const String momentDeleteMessage = 'Ảnh bị xoá khỏi máy chủ và khỏi máy này.';

  // Friend confirmation (US7, ADR-0018 amendment 1).
  static const String askConfirm = 'Nhờ bạn bè xác nhận';
  static const String askConfirmHint = 'Bạn ấy thấy tên, loại và ngày đạt, không thấy ảnh riêng.';
  static const String askConfirmSent = 'Đã gửi yêu cầu. Hết hạn sau 7 ngày.';
  static String askConfirmPending(String name) => 'Đang chờ $name xác nhận';
  static String askConfirmDeclined(String name) => '$name chưa xác nhận. Bạn có thể nhờ lại.';
  static const String friendConfirmed = 'Bạn bè đã xác nhận';
  static const String askCancel = 'Huỷ yêu cầu';

  // Dialogs.
  static const String mergeTitle = 'Máy này đang có dữ liệu';
  static const String mergeMessage =
      'Tài khoản này đã có dữ liệu. Bạn muốn làm gì với dữ liệu đang có trên máy?';
  static const String mergeKeepBoth = 'Gộp dữ liệu trên máy vào tài khoản';
  static const String mergeUseAccount =
      'Chỉ dùng dữ liệu của tài khoản (xoá dữ liệu khách trên máy)';
  static const String signOutPendingTitle = 'Chưa lưu hết lên tài khoản';
  static String signOutPendingMessage(int n) =>
      'Có $n thay đổi chưa lưu lên tài khoản. Nếu đăng xuất bây giờ, các thay đổi này sẽ mất.';
  static const String signOutStay = 'Ở lại';
  static const String signOutAnyway = 'Vẫn đăng xuất';
  static const String deleteTitle = 'Xoá tài khoản?';
  static const String deleteMessage =
      'Tài khoản và mọi dữ liệu lưu online sẽ bị xoá vĩnh viễn, kể cả các báo cáo bạn đã gửi. '
      'Báo cáo người khác gửi về bạn được giữ lại.';
  static const String deleteLocalToo = 'Xoá cả dữ liệu trên máy này';
  static const String deleteRetry = 'Thử lại';
  static const String accountDeleted = 'Đã xoá tài khoản';

  // ---------- 2.2 Nhắc giờ học (spec 009) ----------
  static const String reminderTitle = 'Gret đang đợi bạn 🐟';
  static String reminderBody(String habit, int minutes) =>
      'Tới giờ $habit rồi, chỉ $minutes phút thôi. Mình bắt đầu nhé?';
  static const String reminderChannel = 'Nhắc giờ học';

  // ---------- 4.1 Lịch của thói quen (spec 024) ----------
  static const String scheduleTitle = 'Lịch';
  static const String scheduleStart = 'Bắt đầu lúc';
  static const String scheduleChangeTime = 'Đổi giờ bắt đầu';
  static const String scheduleLength = 'Kéo dài (tối thiểu)';
  static const String scheduleRemind = 'Nhắc khi tới giờ';
  static const String firstHabitTime = 'Học lúc';

  /// Spec 023: at the reminder time, a distracting app on screen is covered.
  static const String reminderInterruptTitle = 'Chặn app gây xao nhãng khi tới giờ';
  static const String reminderInterruptHint =
      'Nếu lúc đó bạn đang mở TikTok, YouTube… Gret sẽ hỏi bạn có chắc muốn vào app không.';
  static const String reminderChannelDescription =
      'Gret nhắc bạn vào giờ học đã đặt cho thói quen.';

  // ---------- Plan sheet ----------
  static const String planSheetTitle = 'Phiên học tiếp theo';
  static const String planHabit = 'Thói quen';
  static const String planDuration = 'Thời lượng';
  static const String planApply = 'Dùng kế hoạch này';

  // ---------- 5.6 Quán San Hô ----------
  static const String planPlace = 'Học ở';
  static const String placeSea = 'Biển của Gret';
  static const String placeCafe = 'Quán San Hô';
  static const String nextPlaceCafe = 'ở Quán San Hô';
  static String cafeSemantics(List<String> names) =>
      'Quán San Hô: Gret đang học cùng ${names.join(', ')}';
  static const String cafeOwnerName = 'Rùa';
  static const String cafeOwnerRole = 'Chủ quán';
  static const String cafeStarfishName = 'Sao';
  static const String subjectMaths = 'Toán';
  static const String subjectLiterature = 'Văn';
  static const String subjectEnglish = 'Tiếng Anh';
  static const String subjectBiology = 'Sinh học';
  static const List<String> cafeStarted = [
    'Chào mừng đến Quán San Hô! Bàn của bạn đây.',
    'Vào đi, cả quán đang học nè.',
  ];
  static const List<String> cafeReturned = [
    'Mừng bạn quay lại! Mình vẫn ở đây.',
    'Quay lại rồi à? Học tiếp cùng nhau nhé.',
    'Không sao, mình cũng hay lạc đề mà.',
  ];
  static const List<String> cafeBreakStarted = [
    'Nghỉ chút thôi, uống ngụm trà nào.',
    'Vươn vai cái đã!',
  ];
  static const List<String> cafeBreakEnded = ['Học tiếp thôi!', 'Hiệp mới, cố lên nào.'];
  static const List<String> cafeHalfway = ['Được nửa đường rồi đó!', 'Bạn đang làm tốt lắm.'];

  /// Ready-made greetings (FR-007) and, at the same index, the replies they can get.
  static const List<String> cafeGreetings = [
    'Chào cả quán!',
    'Cố lên nhé!',
    'Mình nghỉ chút',
    'Cảm ơn nha!',
  ];
  static const List<List<String>> cafeReplies = [
    ['Chào bạn! Ngồi đây nè.', 'Chào bạn, học vui nha!'],
    ['Cùng cố lên!', 'Cố lên, mình cũng đang cố nè.'],
    ['Nghỉ xíu rồi học tiếp nha.', 'Ừ, nghỉ cho khỏe.'],
    ['Không có gì đâu!', 'Có bạn học cùng vui hơn hẳn.'],
  ];

  // ---------- Motivation step ----------
  static String startMinutes(int n) => 'Bắt đầu $n phút';

  /// The one button on a reel (spec 028).
  static const String goStudy = 'Vào học thôi';

  /// Screen-reader action doing what the downward swipe does.
  static const String nextClip = 'Clip kế tiếp';
  static const String reelsDoneTitle = 'Đủ liều rồi, vào việc thôi';
  static String reelsDoneBody(int watched) =>
      'Bạn đã xem $watched clip. Mỗi lần chỉ vậy thôi, để động lực dẫn bạn vào việc '
      'chứ không thành một vòng lướt mới.';
  static const String reelsDoneLater = 'Để sau';

  // ---------- 3.3 Distraction sheet ----------
  static String distractionQuestion(String away) =>
      'Bạn vừa rời đi $away. Xem 1 reel động lực rồi quay lại?';
  static const String distractionWatch = 'Xem reel';
  static const String distractionResume = 'Học tiếp';
  static String distractionBreakHint(int minutes) => 'Có vẻ bạn mệt rồi, nghỉ $minutes phút nhé?';
  static String distractionBreak(int minutes) => 'Nghỉ $minutes phút';

  static const String reelsLoadError = 'Không tải được danh sách reel.';
  static const String reelPlayError = 'Không phát được video này.';
  static const String noMatchingReel = 'Chưa có reel phù hợp.';

  // ---------- Running session ----------
  static const String focusTitle = 'Phiên học';
  static const String sessionOnBreak = 'Đang nghỉ';
  static String sessionRemaining(String clock) => 'Còn $clock';
  static const String openSession = 'Mở phiên học đang chạy';
  static const String focusRemaining = 'Thời gian còn lại';
  static String focusBreakRemaining(String clock) => 'Đang nghỉ – còn $clock';
  static const String focusedLabel = 'Tập trung thực';
  static const String distractionsLabel = 'Số lần xao nhãng';
  static const String finishEarly = 'Kết thúc sớm';
  static const String finishEarlyTitle = 'Kết thúc sớm?';
  static const String finishEarlyMessage = 'Phiên học vẫn được lưu với thời gian bạn đã tập trung.';
  static const String finishEarlyConfirm = 'Kết thúc';

  // ---------- 3.4 Tổng kết (restyled by feature 003) ----------
  static const String summaryTitle = 'Tổng kết';
  static const String summaryWellDone = 'Làm tốt lắm!';
  static const String summaryRecorded = 'Đã ghi nhận phiên học';
  static const String summaryStreakGained = '+1 ngày streak 🔥';
  static const String summaryHabitDone = 'Đã hoàn thành thói quen hôm nay';
  static const String summaryFocused = 'Thời gian tập trung';
  static const String summaryPlanned = 'Thời lượng đã đặt';
  static String summaryMinutes(int minutes) => '$minutes phút';
  static const String summaryAway = 'Thời gian ở ngoài';
  static const String summaryBlocked = 'Reset break đã chặn';
  static const String summaryBreaks = 'Nghỉ có chủ đích';
  static String summaryTimes(int times) => '$times lần';
  static const String summaryRatingPrompt = 'Bạn đánh giá phiên này thế nào?';
  static String summaryStars(int stars) => '$stars sao';
  static const String summaryNote = 'Ghi chú ngắn (không bắt buộc)';
  static String pearlGain(int pearls) => '+$pearls ngọc trai';

  // ---------- Tiến độ ----------
  static const String progressHabits = 'Thói quen';
  static const String progressSessions = 'Phiên học';
  static const String progressEmpty = 'Tiến độ sẽ hiện ở đây sau phiên học đầu tiên.';
  static const String reelsFollowedByStart = 'Bắt đầu học ngay sau khi xem';

  // ---------- Thói quen ----------
  static const String habitsByDay = 'Theo ngày';

  // ---------- 5.3 Gret và biển sống (feature 003) ----------
  static const String seaTitle = 'Biển của Gret';
  static const String greetingMorning = 'Chào buổi sáng';
  static const String greetingAfternoon = 'Chào buổi chiều';
  static const String greetingEvening = 'Chào buổi tối';

  /// Greeting by time of day: before 11:00 morning, before 18:00 afternoon, then evening.
  /// 5.1 The header greeting, followed by the student's name when there is one (spec 007).
  static String greetingFor(DateTime now, String name) =>
      name.isEmpty ? greeting(now) : '${greeting(now)}, $name';

  static String greeting(DateTime now) => now.hour < 11
      ? greetingMorning
      : now.hour < 18
      ? greetingAfternoon
      : greetingEvening;

  static const String clarityClear = 'Biển trong';
  static const String clarityHazy = 'Hơi đục';
  static const String clarityMurky = 'Đục';
  static const String streakLabel = 'chuỗi ngày';
  static String streakDays(int days) => '$days ngày';

  /// Screen-reader label of the streak (same wording as the former streak ring).
  static String streakSemantics(int days) => 'Chuỗi $days ngày học liên tiếp';
  static String clarityPercent(int percent) => '$percent%';
  static String clarityGain(int points) => '+$points% độ trong';
  static const String seaReady = 'Biển của bạn đã sẵn sàng';

  static const String headlineTop = 'Bớt lướt.';
  static const String headlineBottom = 'Học nhiều hơn.';
  static const String gretGoalPrompt = 'Đặt mục tiêu đầu tiên nhé!';

  // ---------- Onboarding (5.1, restyled by feature 003) ----------
  static const String storySkip = 'Bỏ qua';
  static const String storyHello = 'Chào bạn! Mình là Gret. Biển này là biển của bạn đó.';
  static const String storyScroll =
      'Mỗi lần bạn lướt reel quá lâu, biển của mình lại đục đi một chút…';
  static const String storyStudy = 'Còn mỗi phút bạn học, biển lại trong xanh, cá bơi về đông vui.';
  static const String storyCallBack =
      'Lỡ bị app khác kéo đi giữa giờ học? Mình sẽ gọi bạn quay lại.';

  /// Screen-reader label of the story progress segments.
  static String storyProgress(int page, int total) => 'Trang $page/$total';
  static const String appsQuestion = 'App nào hay kéo bạn đi nhất?';
  static const String appsHint =
      'Mở mấy app này lúc đang học, Gret sẽ gọi bạn quay lại. Đổi lại được trong Cài đặt.';
  static const String reelLengthQuestion = 'Bạn thích reel dài bao nhiêu?';
  static String reelSeconds(int seconds) => '$seconds giây';
  static const String continueLabel = 'Tiếp tục';
  static const String firstGoalTitle = 'Mục tiêu đầu tiên của bạn';
  static const String firstGoalMessage =
      'Đặt một mục tiêu và một thói quen nhỏ để bắt đầu ngay hôm nay.';
  static const String enterApp = 'Vào DisGret';
  static String quizStep(int number, int total) => 'Câu $number/$total';

  // ---------- Quiz (spec 015) ----------
  static const String quizNext = 'Tiếp';
  static String quizChooseUpTo(int max, int count) =>
      max >= count ? 'Chọn tất cả những gì đúng với bạn' : 'Chọn tối đa $max';
  static const String quizRetake = 'Làm lại quiz động lực';
  static const String quizRetakeTitle = 'Quiz động lực';
  static const String quizExtra = 'Giúp app hiểu bạn hơn';
  static const String quizExtraSubtitle = '4 câu, khoảng 40 giây, để reel hợp với bạn hơn';
  static const String profileReasons = 'Động lực chính';
  static const String profileFormats = 'Dạng video bạn thích';
  static const String profileTone = 'Kiểu cú hích';
  static String quizSaved(String reasons) => 'Động lực chính của bạn: $reasons';
  static const String quizExtraSaved = 'Đã cập nhật hồ sơ, reel sẽ hợp với bạn hơn';

  // ---------- 5.4 Góc của Gret (feature 004) ----------
  static const String cornerTitle = 'Gret của tôi';
  static const String cornerOpen = 'Mở Góc của Gret';
  static String cornerPearls(int pearls) => '$pearls ngọc trai';
  static const String cornerPearlsHint = 'Mỗi 5 phút tập trung được 1 ngọc trai.';
  static const String cornerTabWardrobe = 'Tủ đồ';
  static const String cornerTabSea = 'Biển';
  static const String cornerTabMascots = 'Linh vật';
  static const String cornerFilterAll = 'Tất cả';

  /// Spec 031: "Gret của tôi", the shop and the wardrobe.
  static const String cornerShop = 'Cửa hàng';
  static const String cornerEnterShop = 'Vào cửa hàng';
  static const String cornerRowMascot = 'Nhân vật';
  static const String cornerRowOutfit = 'Trang sức';
  static const String cornerRowScene = 'Cảnh quan';
  static const String cornerWardrobeTitle = 'Tủ đồ của bạn';
  static const String cornerWardrobeEmpty =
      'Bạn chưa có món nào. Vào cửa hàng để chọn món đầu tiên nhé!';
  static const String cornerWardrobeHint = 'Chạm vào món đồ để mặc hoặc cởi.';
  static const String cornerShopMore = 'Mua thêm';
  static const String cornerInUse = 'Đang dùng';
  static String cornerTrying(String name) => 'Đang thử: $name';
  static String cornerWornList(String names) => 'Đang mặc: $names';
  static const String slotHead = 'Đầu';
  static const String slotEyes = 'Mắt';
  static const String slotNeck = 'Cổ';
  static const String slotBody = 'Thân';
  static const String slotBack = 'Lưng';
  static String cornerOutfitDetail(String slot, String rarity) =>
      'Trang sức ${slot.toLowerCase()} · $rarity · chỉ Gret mặc được';
  static const String cornerSeaDefault = 'Mặc định';
  static const String cornerSeaByPearls = 'Mua bằng ngọc trai';
  static const String cornerSeaByStreak = 'Mở bằng chuỗi ngày học';
  static const String cornerAfterBuy = 'Sau khi mua còn lại';
  static String cornerShort(int pearls) => 'Còn thiếu $pearls ngọc trai';
  static const String cornerLater = 'Để sau';
  static const String rarityCommon = 'Thường';
  static const String rarityRare = 'Hiếm';
  static const String raritySpecial = 'Đặc biệt';
  static const String cornerWearing = 'Đang mặc';
  static const String cornerOwned = 'Đã có';
  static const String cornerFree = 'Có sẵn';
  static const String cornerSoon = 'Sắp có';
  static String cornerStreak(int days) => 'Chuỗi $days ngày';
  static const String cornerNothingWorn = 'Gret chưa mặc gì';
  static const String cornerGretOnly = 'Đồ trong tủ chỉ dành cho Gret. Chọn Gret để mặc thử.';
  static String cornerObtain(int pearls) => 'Mua · $pearls ngọc trai';
  static const String cornerWear = 'Mặc';
  static const String cornerTakeOff = 'Cởi ra';
  static const String cornerChoose = 'Chọn';
  static String cornerNeedStreak(int days) => 'Mở khi bạn đạt chuỗi $days ngày học.';
  static const String cornerPremium = 'Món này sẽ bán bằng tiền thật. Sắp có!';
  static String cornerGot(String name) => '$name đã là của bạn!';
  static String cornerSeaLocked(int days) => 'Mở ở chuỗi $days ngày';

  /// Friends earned by studying (spec 020): progress on the card, the goal in the sheet.
  static String cornerOnTimeProgress(int done, int goal) => '$done/$goal lần đúng giờ';
  static String cornerReturnsProgress(int done, int goal) => '$done/$goal lần quay lại';

  /// Shorter forms for the narrow cards.
  static String cornerOnTimeShort(int done, int goal) => '$done/$goal đúng giờ';
  static String cornerReturnsShort(int done, int goal) => '$done/$goal quay lại';
  static String cornerHoursProgress(double hours, int goal) => '${_tenths(hours)}/$goal giờ';
  static String cornerDaysProgress(int done, int goal) => '$done/$goal ngày';
  static String cornerNeedOnTime(int times) =>
      'Bắt đầu học trong 10 phút sau lời nhắc của thói quen, $times lần.';
  static String cornerNeedReturns(int times) => 'Chọn "Quay lại học" ở màn can thiệp $times lần.';
  static String cornerNeedHours(int hours) => 'Học tập trung tổng cộng $hours giờ.';
  static String cornerNeedDays(int days) => 'Một thói quen đạt $days ngày đã làm.';
  static String cornerSoFar(String progress) => 'Đã được: $progress';

  /// Gret's home in the sea (spec 021).
  static const String cornerDecorTitle = 'Trang trí nhà Gret';
  static const String cornerDecorHint =
      'Đồ trang trí đứng cạnh nhà vỏ ốc của Gret trên biển Hôm nay. Mỗi chỗ đặt được một món.';
  static const String cornerPlace = 'Đặt';
  static const String cornerPutAway = 'Cất đi';
  static const String cornerPlaced = 'Đang đặt';
  static const String cornerDecorDetail = 'Trang trí';

  /// How Quán San Hô is drawn (spec 021).
  static const String cornerCafeTitle = 'Kiểu quán';
  static const String cafeCosy = 'Ấm cúng';
  static const String cafeDiorama = 'Phòng mô hình';

  /// One decimal with a comma, rounded down and without ",0" ("6,5", "10").
  static String _tenths(double value) {
    final tenths = (value * 10).floor();
    return tenths % 10 == 0 ? '${tenths ~/ 10}' : '${tenths ~/ 10},${tenths % 10}';
  }

  static const String cornerPreviousSea = 'Biển trước';
  static const String cornerNextSea = 'Biển sau';

  // ---------- 4.2 Thành tích (spec 031) ----------
  static const String achievementsTitle = 'Thành tích';
  static String achievementsLevels(int reached, int all) => '$reached / $all cấp';
  static String achievementsTotal(int total) => 'Tổng số lần hoàn thành: $total';
  static String achievementsNext(int left, int level) => 'Còn $left lần nữa tới Cấp $level';
  static const String achievementsTop = 'Bạn đã đạt cấp cao nhất!';
  static String achievementsLevel(int level) => 'Cấp $level';
  static String achievementsNeed(int target) => 'Hoàn thành thói quen $target lần.';
  static String achievementsCount(int done, int target) => '$done/$target';
  static const String achievementsReached = 'Đã đạt';
  static const String achievementsNotReached = 'Chưa đạt';
  static const String achievementsHint =
      'Mỗi thói quen mỗi ngày làm xong được tính 1 lần, cộng dồn mọi thói quen. '
      'Khác với 4 huy hiệu "Hành trình 66 ngày" trong màn chi tiết của từng thói quen.';

  // ---------- 3.5 Diji (spec 032). Short, never blaming. ----------
  static const String dijiTitle = 'Dizzy';
  static const String dijiSettingsSubtitle = 'Nhắc nhẹ khi bạn rời Focus quá lâu';
  static const String dijiOn = 'Dizzy đang bật';
  static const String dijiOff = 'Dizzy đang tắt';
  static const String dijiOnHint = 'Nhắc nhẹ khi bạn rời Focus quá lâu';
  static const String dijiThreshold = 'Nhắc sau khi rời bao lâu';
  static String dijiMinutes(int minutes) => '$minutes phút';
  static const String dijiTone = 'Giọng của Dizzy';
  static const String dijiToneGentle = 'Nhẹ nhàng';
  static const String dijiToneDirect = 'Thẳng thắn';
  static const String dijiTonePersistent = 'Kiên trì';

  // Spec 037: the limit written under each choice (ADR-0021, ADR-0022).
  static const String dijiToneGentleNote =
      'Nhắc nhẹ, tối đa 3 lần mỗi phiên. Quay lại học là Dizzy dừng ngay.';
  static const String dijiToneDirectNote =
      'Nói thẳng nhưng vẫn tử tế, tối đa 3 lần mỗi phiên. Quay lại học là Dizzy dừng ngay.';
  static const String dijiTonePersistentNote =
      'Kiên trì: Dizzy nhắc tối đa 5 lần mỗi phiên, 8 lần mỗi ngày. '
      'Quay lại học là Dizzy dừng ngay. Mặc định là Nhẹ nhàng.';
  static const String dijiPersistentThreshold =
      'Kiên trì nhắc sau 2, 5, 8, 12 và 20 phút kể từ lúc bạn rời Focus.';
  static const String dijiDailyToggle = 'Nhắc bắt đầu mỗi ngày';
  static const String dijiDailyNote =
      'Tối đa 2 lần mỗi ngày, im lặng từ 22:00 đến 07:00. Vắng 3 ngày thì Dizzy ngủ. '
      'Không có gì rời khỏi điện thoại.';
  static const String dijiDailyTime = 'Giờ gửi';
  static const String dijiDailyMorning = 'Sáng';
  static const String dijiDailyAfternoon = 'Chiều';
  static const String dijiDailyEvening = 'Tối';
  static const String dijiDailyAsk = 'Dizzy sẽ hỏi bạn một lần trên màn Hôm nay.';
  static String dijiDailyAt(String clock) =>
      'Dizzy gửi lúc khoảng $clock. Máy có thể trễ vài phút.';
  static const String dijiPreviewRow = 'Xem thử';
  static const String dijiPreviewRowHint = 'Dizzy gửi thông báo mẫu sau 5 giây';
  static const String dijiClipToggle = 'Gợi ý clip động lực';
  static const String dijiClipToggleHint = 'Theo lý do bạn đã chọn';
  static const String dijiOnlyInSession = 'Nhắc xao nhãng chỉ trong phiên Focus';
  static const String dijiOnlyInSessionHint = 'Ngoài phiên Dizzy không nhắc xao nhãng';
  static const String dijiQuiet = 'Giờ yên lặng';
  static const String dijiQuietHint = 'Không gửi thông báo trong giờ này';
  static const String dijiQuietNone = 'Không đặt';
  static const String dijiQuietFrom = 'Bắt đầu giờ yên lặng';
  static const String dijiQuietTo = 'Kết thúc giờ yên lặng';
  static const String dijiPrivacyTitle = 'Quyền riêng tư';
  static const String dijiPrivacy =
      'Dizzy chỉ biết bạn đã rời DisGret, không đọc nội dung. Mọi thứ lưu trên máy này.';
  static const String dijiAllowNotifications = 'Cho phép thông báo';
  static const String dijiAllowed = 'Đã cấp';
  static const String dijiDenied = 'Chưa cho phép: Dizzy vẫn hỏi thăm khi bạn quay lại app.';
  static const String dijiFooter = 'Tối đa 3 lần nhắc mỗi phiên. Quay lại là Dizzy dừng.';
  static const String dijiMutedToday = 'Hôm nay Dizzy sẽ không nhắc nữa.';

  // Spec 037: Xem thử screen.
  static const String dijiPreviewTitle = 'Xem thử Dizzy';
  static const String dijiPreviewIntro =
      'Chọn một giọng, Dizzy gửi thông báo mẫu sau 5 giây. Ra màn hình chính hoặc kéo thanh '
      'thông báo xuống để xem.';
  static const String dijiPreviewGentle = 'Nhẹ nhàng';
  static const String dijiPreviewGentleHint = 'Một lời nhắc, rồi một gợi ý xem 1 clip.';
  static const String dijiPreviewDirect = 'Thẳng thắn';
  static const String dijiPreviewDirectHint = 'Hai lời nhắc ngắn gọn, nói thẳng.';
  static const String dijiPreviewPersistent = 'Kiên trì';
  static const String dijiPreviewPersistentHint =
      'Năm lời nhắc cách nhau 5 giây, từ nhẹ đến lúc Dizzy đi ngủ.';
  static const String dijiPreviewDaily = 'Nhắc bắt đầu mỗi ngày';
  static const String dijiPreviewDailyHint = 'Một lời nhắc đầu ngày và một lời nhắc sau đó.';
  static const String dijiPreviewSend = 'Xem thử';
  static String dijiPreviewWaiting(int count) =>
      count > 1 ? 'Dizzy đang gửi $count thông báo…' : 'Dizzy gửi sau 5 giây…';
  static const String dijiPreviewDone = 'Đã gửi. Kéo thanh thông báo xuống để xem.';
  static const String dijiPreviewAndroidOnly = 'Thông báo chỉ có trên Android.';
  static const String dijiPreviewNoPermission =
      'Chưa cho phép thông báo nên bạn sẽ không thấy mẫu. Bật trong Cài đặt > Dizzy.';

  // Spec 037: one-time messages on Hôm nay (copy-bank.md).
  static const String dizzyAskTime = 'Bạn học hiệu quả nhất lúc nào?';
  static const String dizzyAskTimeHint = 'Dizzy sẽ nhắc bắt đầu vào giờ đó.';
  static const String dizzyAskLater = 'Để sau';
  static const String dizzyToneBack =
      'Dizzy thấy bạn vuốt bỏ vài lần, nên từ mai Dizzy nhắc nhẹ nhàng lại nhé. '
      'Muốn đổi lại thì vào Cài đặt > Dizzy.';
  static const String dizzyLess =
      'Dizzy sẽ nhắc ít lại một tuần cho đỡ phiền. Hết tuần Dizzy quay lại như cũ.';
  static const String dizzyGotIt = 'Ok';

  // Notifications.
  static const String dijiChannel = 'Dizzy';
  static const String dijiChannelDescription = 'Nhắc khi bạn rời phiên học quá lâu';
  static const String dijiPersistentChannel = 'Dizzy kiên trì';
  static const String dijiPersistentChannelDescription =
      'Dizzy nhắc nhiều hơn một chút sau khi bạn rời Focus, rồi tự dừng';
  static const String dijiDailyChannel = 'Dizzy nhắc bắt đầu';
  static const String dijiDailyChannelDescription =
      'Tối đa 2 lần mỗi ngày để bạn bắt đầu học, im lặng từ 22:00 đến 07:00';
  static const String dijiActionStudy = 'Quay lại học';
  static const String dijiActionBreak = 'Nghỉ có chủ đích';
  static const String dijiActionClip = 'Xem 1 clip';
  static const String dijiActionOpen = 'Mở DisGret';
  static String dijiAwayTitle(int minutes) => 'Bạn rời Focus $minutes phút rồi';
  static String dijiGentleBody(bool direct) => direct
      ? 'Phiên học vẫn đang chờ. Quay lại làm tiếp nhé.'
      : 'Không sao, ai cũng lạc đường một chút. Quay lại chỉ cần 5 phút thôi.';
  static const String dijiClipTitle = 'Diji tìm được 1 clip cho bạn';
  static String dijiClipBody(bool direct) => direct
      ? 'Xem một clip ngắn rồi vào học luôn.'
      : 'Xem xong Diji đưa bạn quay lại, không có clip tiếp theo.';
  static String dijiLastTitle(bool direct) => direct ? 'Lần nhắc cuối' : 'Diji nhắc lần cuối nhé';
  static String dijiLastBody(bool direct) => direct
      ? 'Từ giờ Diji im lặng đến hết phiên. Quay lại khi bạn sẵn sàng.'
      : 'Diji sẽ im lặng đến hết phiên này. Bạn quay lại lúc nào cũng được.';
  static const String dijiSleepTitle = 'Khuya rồi, ngủ thôi';
  static String dijiSleepBody(bool direct) => direct
      ? 'Học lúc này khó vào. Tắt máy và đi ngủ nhé.'
      : 'Bạn đã cố gắng rồi. Nghỉ ngơi cũng là một phần của việc học.';

  // The sheet on return.
  static String dijiSheetTitle(String away) => 'Bạn rời Focus $away rồi';
  static String dijiSheetBody(bool direct) =>
      direct ? 'Chọn bước tiếp theo nhé.' : 'Diji ở đây để giúp, không phải để trách. Bạn cần gì?';
  static const String dijiSheetStudy = 'Quay lại 5 phút thôi';
  static const String dijiSheetStudyHint = 'Bắt đầu nhỏ. Hết 5 phút muốn dừng cũng được.';
  static const String dijiSheetClip = 'Xem 1 clip động lực';
  static const String dijiSheetClipHint = 'Chọn theo lý do của bạn';
  static const String dijiSheetBreak = 'Mình cần nghỉ thật';
  static String dijiSheetBreakHint(int minutes) => 'Mở Nghỉ có chủ đích, hẹn giờ $minutes phút';
  static const String dijiMuteToday = 'Hôm nay đừng nhắc nữa';
  static const String dijiSleepSheetStudy = 'Kết thúc phiên, đi ngủ';
  static const String dijiSleepSheetStudyHint = 'Phần đã học vẫn được lưu.';
  static const String dijiSleepSheetKeep = 'Học tiếp';

  // The clip screen.
  static const String dijiPickTitle = 'Diji chọn cho bạn';
  static const String dijiPickWhy = 'Vì sao Diji chọn clip này';
  static String dijiPickReason(String reason) => 'Lý do: $reason';
  static String dijiPickBecause(String reason) =>
      'Bạn chọn "$reason" làm động lực khi trả lời quiz';
  static const String dijiPickGeneral = 'Clip hợp lúc vừa rời phiên học';
  static String dijiPickLength(int seconds) => 'Clip ngắn, $seconds giây';
  static String dijiPickWatch(int seconds) => 'Xem clip · $seconds giây';
  static const String dijiPickOnlyOne =
      'Chỉ có 1 clip. Xem xong Diji đưa bạn quay lại học, không có clip tiếp theo.';
  static const String dijiPickNone = 'Chưa có clip phù hợp lúc này.';

  // The return screen.
  static const String dijiBackTitle = 'Quay lại rồi, giỏi lắm';
  static String dijiBackBody(int times) => times > 0
      ? 'Hôm nay bạn đã quay lại $times lần. Lạc đường không sao, quay lại được mới quan trọng.'
      : 'Lạc đường không sao, quay lại được mới quan trọng.';
  static const String dijiBackFirst = 'phút đầu tiên';
  static const String dijiBackHint = 'Hết 5 phút, dừng hay học tiếp đều được.';
  static const String dijiBackStart = 'Bắt đầu 5 phút';
  static const String dijiBackLater = 'Để sau';
  static const String dijiMilestoneDone =
      'Xong 5 phút đầu rồi, giỏi lắm. Dừng hay học tiếp đều được.';

  // Screen reader labels of the four drawings.
  static const String dijiLabelCalm = 'Diji đang canh';
  static const String dijiLabelAlert = 'Diji thấy bạn rời đi';
  static const String dijiLabelCheer = 'Diji vui vì bạn quay lại';
  static const String dijiLabelSleep = 'Diji đang ngủ';

  // ---------- 4.3 Mục tiêu học kỳ (spec 033) ----------
  static const String termTitle = 'Mục tiêu học kỳ';
  static const String termEmpty =
      'Đầu kỳ là lúc đặt mục tiêu. Mình xem điểm kỳ trước để gợi ý mức vừa sức nhé.';
  static const String termStart = 'Đặt mục tiêu kỳ mới';
  static const String termPast = 'Kỳ đã qua';
  static String termRange(String from, String to) => '$from – $to';
  static const String termHighSchool = 'Học sinh';
  static const String termUniversity = 'Sinh viên';
  static const String termStartDate = 'Bắt đầu kỳ';
  static const String termEndDate = 'Kết thúc kỳ';
  static const String termMidDate = 'Thi giữa kỳ';
  static const String termFinalDate = 'Thi cuối kỳ';
  static const String termAddSubject = 'Thêm môn';
  static const String termSubjectName = 'Tên môn';
  static const String termPrevious = 'Kỳ trước';
  static const String termTarget = 'Mục tiêu kỳ này';
  static const String termScaleHint = 'Thang điểm 10';
  static const String termMidWeight = 'Giữa kỳ chiếm';
  static const String termHabit = 'Đo bằng thói quen';
  static const String termNoHabit = 'Chưa gắn thói quen';
  static const String termDaysPerWeek = 'Số ngày học mỗi tuần';
  static const String termMinutes = 'Số phút mỗi ngày';
  static const String termProject = 'Đồ án hoặc bài nộp';
  static const String termProjectNone = 'Không có';
  static const String termRemoveSubject = 'Bỏ môn này';
  static const String termDecrease = 'Giảm điểm';
  static const String termIncrease = 'Tăng điểm';
  static String adviceHigh(String target, String rise, String suggested) =>
      'Bạn đặt $target, tăng $rise hơi cao. Diji gợi ý $suggested, giữa kỳ nâng sau.';
  static String adviceFine(String rise) => 'Tăng $rise, vừa sức nếu học đều.';
  static const String adviceStrong = 'Bạn đang học tốt môn này.';
  static const String adviceKeep = 'Giữ vững phong độ cũng là một mục tiêu tốt.';
  static String adviceUse(String score) => 'Dùng $score';
  static String termConfirm(int count) => 'Chốt $count mục tiêu';
  static const String termPlanTitle = 'Kế hoạch học kỳ';
  static String termPlanIntro(String target) =>
      'Mình chia mục tiêu $target thành các mốc nhỏ. Mỗi mốc đạt là có ngọc trai.';
  static const String termBegin = 'Bắt đầu học kỳ';
  static const String planSteady = 'Học đều nền tảng';
  static String planSteadyHint(int minutes, int days) =>
      'Ôn $minutes phút mỗi ngày, ít nhất $days ngày mỗi tuần';
  static const String planSteadyNoHabit = 'Gắn một thói quen để Diji đo được';
  static const String planMid = 'Kiểm tra giữa kỳ';
  static const String planMidHint = 'Nhập điểm khi có. Diji nhắc trước 3 ngày';
  static const String planProject = 'Nộp đồ án đúng hạn';
  static const String planProjectHint = 'Diji nhắc trước 3 ngày';
  static String planFinal(String target) => 'Thi cuối kỳ · mục tiêu $target';
  static String planFinalHint(bool measured) => measured
      ? 'Đạt mục tiêu +30, gần đạt (cách không quá 0.5) +15, học đủ 80% kế hoạch +10'
      : 'Đạt mục tiêu +30, gần đạt (cách không quá 0.5) +15';
  static String termProblemText(String key) => switch (key) {
    'noSubjects' => 'Thêm ít nhất một môn.',
    'tooShort' => 'Một học kỳ cần dài ít nhất 8 tuần.',
    'endsInPast' => 'Ngày kết thúc kỳ đã qua.',
    'datesOutOfOrder' => 'Thứ tự ngày: bắt đầu, giữa kỳ, cuối kỳ, kết thúc.',
    'examsTooSoon' => 'Ngày thi phải cách hôm nay ít nhất 3 ngày.',
    'overlaps' => 'Kỳ mới phải bắt đầu sau khi kỳ trước kết thúc.',
    'openTermExists' => 'Bạn đang có một kỳ chưa kết thúc.',
    _ => 'Chưa bắt đầu được học kỳ.',
  };
  static String subjectTarget(String target) => 'Mục tiêu $target';
  static String subjectMid(String score) => 'Giữa kỳ $score';
  static String subjectFinal(String score) => 'Cuối kỳ $score';
  static String subjectPlan(int percent) => 'Kế hoạch học: $percent%';
  static const String subjectEnterMid = 'Nhập điểm giữa kỳ';
  static String subjectMidFrom(String date) => 'Nhập điểm giữa kỳ từ $date';
  static const String subjectEnterFinal = 'Nhập điểm cuối kỳ';
  static String subjectFinalFrom(String date) => 'Nhập điểm cuối kỳ từ $date';
  static const String subjectSeeResult = 'Xem kết quả';
  static const String subjectProjectDone = 'Đánh dấu đã nộp đồ án';
  static const String subjectHabitGone =
      'Thói quen đã gắn không còn nữa. Phiên đã lưu vẫn được tính.';
  static const String subjectProjectMarked = 'Đồ án: đã nộp';
  static String subjectEarned(int pearls) => 'Đã nhận $pearls ngọc trai';
  static const String subjectRemoveConfirm = 'Bỏ môn này khỏi học kỳ?';
  static const String midTitle = 'Giữa kỳ, xem lại nhé';
  static const String midScore = 'Điểm giữa kỳ';
  static String midAssume(int weight) => 'Tính theo: giữa kỳ $weight%, cuối kỳ ${100 - weight}%.';
  static String midNeed(String target, String need) => 'Để đạt $target, cuối kỳ cần khoảng $need.';
  static String midSecured(String target) => 'Bạn gần như đã chắc $target. Giữ phong độ nhé.';
  static String midOutOfReach(String target, String best) =>
      '$target không còn kịp. Cao nhất có thể đạt là $best.';
  static String midKeep(String target) => 'Giữ mục tiêu $target';
  static const String midKeepHint = 'Mục tiêu giữ nguyên';
  static String midLower(String target) => 'Đổi sang $target';
  static const String midLowerHint = 'Mục tiêu mới vẫn tính thưởng đầy đủ';
  static const String midLock = 'Điểm đã lưu thì không sửa được.';
  static const String midRewards = 'Thưởng cuối kỳ';
  static const String rewardReached = 'Đạt mục tiêu';
  static const String rewardNear = 'Gần đạt';
  static const String rewardPlan = 'Học đủ kế hoạch';
  static const String rewardSteady = 'Học đều nền tảng';
  static const String rewardMid = 'Điểm giữa kỳ';
  static const String rewardProject = 'Nộp đồ án';
  static String rewardReachedHint(String target) => 'Điểm từ $target';
  static const String rewardNearHint = 'Cách mục tiêu không quá 0.5';
  static const String rewardPlanHint = 'Hoàn thành từ 80% kế hoạch, bất kể điểm';
  static const String finalTitle = 'Điểm cuối kỳ';
  static const String finalConfirmTitle = 'Lưu điểm cuối kỳ?';
  static String finalConfirm(String score) => 'Điểm $score sẽ được khoá, không sửa được nữa.';
  static const String finalSave = 'Lưu điểm';
  static String finalResult(String name, String score) => '$name: $score điểm';
  static String finalAbove(String target) =>
      'Bạn đạt mục tiêu $target. Cảm ơn bạn đã đi cùng Diji.';
  static String finalBelow(String target) =>
      'Mục tiêu là $target. Điểm số không phải tất cả, công sức của bạn vẫn đáng ghi nhận.';
  static const String finalTotal = 'Tổng nhận';
  static const String finalCapped = 'Đã chạm trần 150 ngọc trai của học kỳ.';
  static const String finalRemarkTitle = 'Diji ghi nhận về bạn';
  static String finalRemark(String time, int minutes) =>
      'Bạn học nhiều nhất vào $time, mỗi phiên thường khoảng $minutes phút.';
  static const String finalNoRemark = 'Chưa đủ phiên học để Diji nhận xét.';
  static const String timeMorning = 'buổi sáng';
  static const String timeAfternoon = 'buổi trưa và chiều';
  static const String timeEvening = 'buổi tối';
  static const String timeNight = 'đêm khuya';
  static const String finalSelfReported = 'Điểm do bạn tự nhập và chỉ lưu trên máy này.';
  static const String done = 'Xong';
  static const String signOutGoalsTitle = 'Mục tiêu và cột mốc sẽ bị xoá';
  static const String signOutGoalsMessage =
      'Mục tiêu học kỳ, cột mốc và ảnh chỉ lưu trên máy này, chưa đồng bộ lên tài khoản. '
      'Đăng xuất sẽ xoá chúng và không khôi phục được.';

  // ---------- 4.4 Cột mốc đời thật (spec 033) ----------
  static const String milestoneEntry = 'Cột mốc';
  static const String milestoneTitle = 'Cột mốc đời thật';
  static const String milestoneIntro =
      'Những điều bạn muốn đạt ngoài app. Thói quen hằng ngày là bước nhỏ, cột mốc là đích đến.';
  static const String milestonePursuing = 'Đang theo đuổi';
  static const String milestoneAchievedTab = 'Đã đạt';
  static const String milestoneNone = 'Chưa có cột mốc nào. Bấm + để đặt cột mốc đầu tiên.';
  static const String milestoneNoneAchieved = 'Chưa có cột mốc đã đạt.';
  static const String milestoneAdd = 'Thêm cột mốc';
  static const String milestoneNew = 'Cột mốc mới';
  static const String milestoneWhat = 'Bạn muốn đạt điều gì?';
  static const String milestoneWhatHint = 'Ví dụ: Đạt IELTS 6.5';
  static const String milestoneNameRequired = 'Hãy ghi điều bạn muốn đạt.';
  static const String milestoneKind = 'Loại';
  static const String milestoneStudy = 'Học tập';
  static const String milestoneHealth = 'Sức khoẻ';
  static const String milestoneWork = 'Công việc';
  static const String milestonePersonal = 'Cá nhân';
  static const String milestoneDue = 'Dự kiến đạt vào';
  static const String milestoneProof = 'Cách xác nhận khi đạt';
  static const String milestoneSelf = 'Tự xác nhận';
  static const String milestonePhoto = 'Kèm ảnh';
  static const String milestoneProofHint =
      'Kèm ảnh nhận nhiều ngọc trai hơn. Ảnh chỉ lưu trên máy này và xoá được.';
  static const String milestoneReward = 'Thưởng khi đạt';
  static const String milestoneRewardCap = 'Tối đa 40 ngọc trai từ cột mốc mỗi tuần.';
  static const String milestoneCreate = 'Tạo cột mốc';
  static const String milestoneMark = 'Đánh dấu đạt';
  static String milestoneWait(String date) => 'Đánh dấu được từ $date';
  static const String milestoneRemove = 'Xoá cột mốc';
  static const String milestoneRemoveConfirm = 'Xoá cột mốc này?';
  static const String milestoneConfirmTitle = 'Bạn đã đạt cột mốc này?';
  static const String milestoneConfirmBody = 'Sau khi xác nhận thì không sửa hay xoá được.';
  static const String milestonePickLibrary = 'Chọn ảnh từ máy';
  static const String milestonePickCamera = 'Chụp ảnh';
  static const String milestoneWithoutPhoto = 'Xác nhận không kèm ảnh';
  static const String milestonePhotoFailed = 'Chưa lấy được ảnh. Bạn thử lại nhé.';
  static const String milestoneDoneKicker = 'Cột mốc hoàn thành';
  static String milestoneDoneTitle(String title) => 'Bạn đã đạt: $title';
  static const String milestonePhotoKept = 'Ảnh xác nhận đã kèm';
  static const String milestonePhotoLocal = 'Chỉ lưu trên máy này';
  static const String milestonePhotoDelete = 'Xoá ảnh';
  static const String milestonePhotoDeleteConfirm =
      'Xoá ảnh này khỏi máy? Ngọc trai đã nhận vẫn giữ nguyên.';
  static const String milestonePhotoLabel = 'Ảnh xác nhận cột mốc';
  static const String milestoneRewardGot = 'Thưởng cột mốc';
  static const String milestoneOverCap = 'Tuần này đã đủ 40 ngọc trai từ cột mốc.';

  // Reminders before a date (spec 033 user story 4).
  static const String planReminderToggle = 'Nhắc trước mốc';
  static const String planReminderToggleHint = 'Một lời nhắc nhẹ trước 3 ngày, lúc 18:00';
  static const String planReminderChannel = 'Nhắc mốc học kỳ và cột mốc';
  static const String planReminderTitle = 'Còn 3 ngày nữa';
  static String planReminderMid(String subject) => 'thi giữa kỳ $subject';
  static String planReminderFinal(String subject) => 'thi cuối kỳ $subject';
  static String planReminderProject(String subject) => 'hạn nộp bài $subject';
  static String planReminderBody(List<String> items, bool direct) => direct
      ? 'Còn 3 ngày: ${items.join(', ')}.'
      : 'Còn 3 ngày tới ${items.join(', ')}. Chuẩn bị từng chút một là đủ.';

  // ---------- 1.2 Thư viện clip (spec 035) ----------
  static const String reelCacheTitle = 'Clip đã tải';
  static String reelCacheSize(int megabytes) =>
      megabytes == 0 ? 'Chưa tải clip nào' : 'Đang dùng $megabytes MB trên máy';
  static const String reelCacheClear = 'Xoá';

  // ---------- 5.5 Bản đồ biển (feature 005) ----------
  static const String mapView = 'Bản đồ';
  static const String mapTitle = 'Bản đồ biển';
  static String mapExploration(String sea, int percent) => '$sea · Độ khám phá $percent%';
  static const String mapUnknown = 'Vùng chưa biết';

  /// A pearl sea Gret owns, as its own island (spec 014).
  static const String mapGretSea = 'Biển của Gret';
  static const String mapChooseSea = 'Chọn làm biển của Gret';
  static const String mapSeaInUse = 'Đang dùng';
  static String mapSeaSemantics(String sea) => '$sea, biển của Gret';
  static const String mapZoomIn = 'Phóng to';
  static const String mapZoomOut = 'Thu nhỏ';
  static const String mapToGret = 'Về chỗ Gret';
  static String mapExplored(int percent) => 'Đã khám phá $percent%';
  static const String mapHint = 'Sương mù tan dần mỗi ngày bạn làm thói quen.';
  static String mapRegionLine(String sea, int percent) => '$sea · $percent%';
  static String mapDays(int days, int total) => '$days/$total';
  static String mapDaysLong(int days, int total) => '$days/$total ngày';
  static const String mapStageHidden = 'Chưa khám phá';
  static const String mapStageFound = 'Đã tìm thấy';
  static const String mapStageWarmUp = 'Khởi động';
  static const String mapStageSteady = 'Bền bỉ';
  static const String mapStageSolid = 'Vững vàng';
  static const String mapStageFormed = 'Thành thói quen';
  static const String mapFishCave = 'Hang cá';
  static const String mapShipwreck = 'Tàu đắm';
  static const String mapKelpGarden = 'Vườn tảo';
  static const String mapTreasure = 'Kho báu';
  static const String mapCoralTemple = 'Đền san hô';
  static const String mapOldAnchor = 'Mỏ neo cổ';
  static String mapDiscoverHint(String habit) => 'Làm "$habit" lần đầu để khám phá điểm này.';
  static const String mapEmptyRegion = 'Vùng này chưa có điểm nào. Thêm một thói quen để khám phá.';
  static const String mapGretHere = 'Gret đang ở đây';
  static String mapRegionSemantics(String goal, String sea, int percent) =>
      'Vùng $goal, $sea, đã khám phá $percent%';
  static String mapPointSemantics(String habit, String kind, String progress) =>
      '$habit: $kind, $progress';
  static String mapHiddenSemantics(String habit) => '$habit: chưa khám phá';

  static const String moodHappy = 'đang vui';

  /// What screen readers hear for the round Gret (spec 027), for example "Gret đang vui".
  static String gretMood(String mood) => 'Gret $mood';

  // The round Gret's five drawings and the eight friends (spec 028), as screen readers say them.
  static const String gretLabelHappy = 'Gret đang vui';
  static const String gretLabelCalm = 'Gret đang tập trung, đeo tai nghe';
  static const String gretLabelSleep = 'Gret đang ngủ';
  static const String gretLabelCheer = 'Gret đang reo mừng';
  static const String gretLabelAway = 'Gret đang lo lắng';
  static String friend(String name) => 'Bạn $name';
  static String friendName(String species) => switch (species) {
    'octopus' => 'Bạch tuộc',
    'crab' => 'Cua',
    'jellyfish' => 'Sứa',
    'penguin' => 'Chim cánh cụt',
    'pufferfish' => 'Cá nóc',
    'seahorse' => 'Cá ngựa',
    'starfish' => 'Sao biển',
    'turtle' => 'Rùa',
    'hermit' => 'Cua ẩn sĩ',
    'whale' => 'Cá voi',
    _ => species,
  };
  static const String moodNeutral = 'đang bình thường';
  static const String moodSad = 'đang buồn';
  static const String moodFocused = 'đang tập trung';
  static const String moodSleeping = 'đang ngủ';
  static const String moodCelebrating = 'đang ăn mừng';
  static const String moodLove = 'đang thương bạn';
  static const String moodSurprised = 'đang ngạc nhiên';
  static const String moodProud = 'đang tự hào';
  static const String moodWink = 'đang nháy mắt';

  /// Screen-reader description of a sea scene (spec FR-018).
  static String seaSemantics(String mood, int percent) => 'Gret $mood. Biển trong $percent%.';

  /// What Gret says when tapped, by mood. Encouraging, never blaming (spec FR-008).
  static const List<String> gretHappy = [
    'Biển trong veo luôn! Hôm nay mình bơi được xa ghê.',
    'Bạn học đều quá, mình thấy rõ cả san hô dưới đáy!',
    'Cảm ơn bạn đã giữ biển sạch nha.',
    'Hôm nay mình vui lắm. Học thêm chút nữa không?',
    'Nước trong thế này, mình muốn nhảy lên khỏi mặt biển luôn!',
  ];
  static const List<String> gretNeutral = [
    'Biển hơi lăn tăn. Một phiên ngắn là trong lại ngay.',
    'Mình ổn! Học 5 phút với mình không?',
    'Hôm nay mình đợi bạn đó.',
    'Mỗi phút học là một chút nước trong hơn.',
    'Bắt đầu nhỏ thôi cũng được mà.',
  ];
  static const List<String> gretSad = [
    'Biển hơi đục rồi… Học 5 phút với mình nhé?',
    'Không sao đâu, mình bắt đầu lại từ hôm nay.',
    'Mình nhớ bạn. Quay lại học chút nha?',
    'Chỉ cần một phiên là biển đỡ đục nhiều rồi.',
    'Từng chút một thôi, mình đi cùng bạn.',
  ];
  static const List<String> gretFocused = [
    'Mình đang tập trung cùng bạn đây!',
    'Biển đang trong dần lên kìa.',
    'Cố lên, sắp xong rồi!',
  ];
  static const List<String> gretSleeping = [
    'Zzz… Nghỉ ngơi cũng là một phần của học.',
    'Hết giờ nghỉ mình gọi bạn nha.',
  ];
  static const List<String> gretCelebrating = [
    'Tuyệt vời! Biển trong hơn hẳn rồi!',
    'Bạn làm được rồi, mình tự hào lắm!',
  ];
  static const List<String> gretLove = [
    'Mình thương bạn nhất luôn!',
    'Có bạn học cùng, mình vui ghê.',
  ];
  static const List<String> gretSurprised = [
    'Ồ! Bạn giữ thói quen lâu thế rồi sao?',
    'Một cột mốc mới kìa!',
  ];
  static const List<String> gretProud = [
    'Bạn quay lại học rồi, mình tự hào lắm!',
    'Trọn một phiên luôn, giỏi quá!',
  ];
  static const List<String> gretWink = [
    'Bí mật nhỏ: học 5 phút là biển trong hơn đó.',
    'Hôm nay mình cùng cố nha!',
  ];
}
