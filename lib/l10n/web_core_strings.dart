// 5.4 Vietnamese strings of the core web screens (spec 038, phase 2): Today, Focus, Plan, Stats,
// Sổ theo dõi and Cửa hàng. Same rule as ADR-0005: no UI text inside widgets.
class WebCore {
  WebCore._();

  // ---- Shared ----
  static const String notEnoughData = 'Chưa đủ dữ liệu';
  static String minutes(int m) => '$m phút';

  // ---- Today ----
  static String todayLeft(int n) => 'Còn $n việc nữa là xong hôm nay';
  static const String todayAllDone = 'Xong hết rồi, hôm nay gọn!';
  static const String todayNone = 'Hôm nay chưa có việc nào';
  static String heroStreak(int n) => '$n';
  static const String heroStreakLabel = 'ngày liên tục';
  static String heroMinutes(int n) => '$n';
  static const String heroMinutesLabel = 'phút tập trung';
  static const String seaName = 'Biển ban ngày';
  static const String seaNameNight = 'Biển đêm';
  static String dizzyCardTitle(int left) =>
      left > 0 ? 'Dizzy có $left việc đang chờ bạn' : 'Dizzy khen bạn hôm nay';
  static String dizzyCardBody(int done, int total) {
    if (total == 0) return 'Thêm một việc nhỏ, Dizzy sẽ ngồi cạnh bạn lúc làm.';
    if (done >= total) return 'Bạn xong $done trên $total việc. Nghỉ một chút nhé.';
    return 'Xong $done trên $total việc rồi. Thêm 1 việc nữa là một ngày đẹp.';
  }

  static const String startFocus = 'Bắt đầu Focus';
  static const String openPlan = 'Mở kế hoạch';
  static String tasksCount(int done, int total) => '$done/$total việc';
  static const String tasksHint = 'Tick khi xong, không cần giờ cố định';
  static const String tasksList = 'Việc hôm nay';
  static const String addTask = 'Thêm việc hôm nay';
  static const String addTaskName = 'Tên việc';
  static const String addTaskMinutes = 'Số phút';
  static const String addTaskSave = 'Thêm';
  static const String addTaskCancel = 'Huỷ';
  static const String addTaskNeedName = 'Gõ tên việc trước nhé';
  static const String weekThis = 'Tuần này';
  static const String emptyTodayTitle = 'Chưa có việc nào cho hôm nay';
  static const String emptyTodayBody = 'Thêm việc đầu tiên: một việc nhỏ cũng được.';
  static const String sessionRunning = 'Một phiên Focus đang chạy';
  static const String goToFocus = 'Về Focus';
  static String taskMinutes(int m) => '$m phút';
  static String taskDone(String name) => '$name, đã xong';
  static String taskTodo(String name) => '$name, chưa xong';

  // ---- Focus ----
  static const String focusPickTitle = 'Hôm nay học gì?';
  static const String focusPickHint = 'Chọn một việc và số phút, rồi bắt đầu.';
  static const String focusNoTask = 'Chưa có việc nào để học';
  static const String focusNoTaskBody = 'Thêm một việc ở Trang chủ, rồi quay lại đây.';
  static const String focusGoToday = 'Đến Trang chủ';
  static const String focusMinutesLabel = 'Số phút';
  static const String focusStart = 'Bắt đầu';
  static const String focusPause = 'Tạm dừng';
  static const String focusResume = 'Tiếp tục';
  static const String focusFinish = 'Kết thúc';
  static String focusedOf(int focused, int planned) =>
      'Đã tập trung $focused phút trên $planned phút';
  static const String focusPaused = 'Đang tạm dừng';
  static const String focusDoneTitle = 'Xong phiên rồi';
  static const String focusAutoSaved =
      'Phiên xong trong lúc tab đã đóng, nên đã được lưu. Lúc tab đóng không tính là tập trung.';
  static String focusDoneBody(int minutes, int pearls) =>
      'Bạn tập trung $minutes phút và được $pearls ngọc trai.';
  static const String focusFeeling = 'Cảm giác sau phiên học';
  static const String focusNote = 'Ghi chú ngắn (không bắt buộc)';
  static const String focusSave = 'Lưu phiên';
  static const String focusSaved = 'Đã lưu';
  static const String focusSaveFeeling = 'Lưu cảm giác';
  static const String focusAgain = 'Học tiếp';
  static const String dizzyKeeps = 'Dizzy canh giúp bạn. Cứ tập trung nhé.';
  static const List<String> feelingLabels = ['Tệ', 'Mệt', 'Bình thường', 'Tốt', 'Rất tốt'];
  static String stars(int n) => '$n sao';

  static const String panelTitle = 'Khi bạn rời tab';
  static const String panelIntro =
      'Trình duyệt chỉ cho biết tab Focus có đang hiện và cửa sổ có đang được chọn hay không. '
      'Dizzy không biết bạn đi đâu, chỉ biết bạn đã rời bao lâu.';
  static const String panelTabLabel = 'Dizzy vẫn ở đây nè';
  static const String panelOtherTab = 'YouTube';
  static const String panelStepLeave = 'Ngay khi bạn rời tab';
  static const String panelStepLeaveBody = 'Tên tab đổi thành "Dizzy vẫn ở đây nè".';
  static const String panelStepNotify = 'Sau một lúc (nếu bạn cho phép)';
  static const String panelStepNotifyBody = 'Một thông báo của trình duyệt, chỉ một lần.';
  static const String panelStepReturn = 'Khi bạn quay lại';
  static const String panelStepReturnBody =
      'Dizzy hiện ra, nói bạn đã đi bao lâu và hỏi tiếp thế nào.';
  static const String panelFoot =
      'Thông báo chỉ bật khi bạn tự bấm cho phép trong Cài đặt. Nhật ký rời tab nằm trên máy này.';

  // ---- Plan ----
  static const String planTitle = 'Kế hoạch';
  static const String planAdd = 'Thêm việc';
  static const String planAddDay = 'Thêm việc';
  static String planAddDayLabel(String day) => 'Thêm việc vào $day';
  static const String planNoTasks = 'Chưa có việc';
  static const String subjectsTitle = 'Môn học kỳ này';
  static const String midtermButton = 'Nhập điểm giữa kỳ';
  static const String midtermTitle = 'Điểm giữa kỳ';
  static const String midtermSubject = 'Môn';
  static const String midtermScore = 'Điểm (0 đến 10)';
  static const String midtermSave = 'Lưu điểm';
  static const String midtermBad = 'Điểm từ 0 đến 10, ví dụ 7,5';
  static const String midtermNotYet = 'Chưa đến ngày giữa kỳ hoặc đã nhập rồi';
  static String subjectPlan(int days, int minutes) =>
      'Kế hoạch của bạn: $days buổi mỗi tuần, $minutes phút mỗi buổi';
  static String subjectScores(String previous, String target, String? mid) =>
      'Điểm kỳ trước $previous, mục tiêu $target. Điểm giữa kỳ: ${mid ?? 'chưa nhập'}';
  static const String noTermTitle = 'Chưa có môn học kỳ này';
  static const String noTermBody = 'Đặt mục tiêu học kỳ trên điện thoại, môn học sẽ hiện ở đây.';

  // ---- Stats ----
  static const String statsTitle = 'Thống kê';
  static const String statsEyebrowWeek = 'So với chính bạn tuần trước';
  static const String statsEyebrowTerm = 'Từ đầu học kỳ đến hôm nay';
  static const List<String> statsSegments = ['Tuần này', 'Học kỳ', notebookTitle];
  static const String statsSegmentsLabel = 'Khoảng thời gian';
  static const String remarkLabel = 'Dizzy nhận xét tuần này';
  static const String remarkAction = 'Đặt lại giờ học';
  static const String statFocusTime = 'Thời gian tập trung';
  static const String statRealFocus = 'Tập trung thật';
  static const String statLeaves = 'Rời Focus';
  static const String statTicked = 'Đã tick hôm nay';
  static String statUp(int pct) => 'Tăng $pct% so với tuần trước';
  static String statDown(int pct) => 'Giảm $pct% so với tuần trước';
  static const String statSame = 'Bằng tuần trước';
  static const String statNoPrev = 'Chưa có tuần trước để so';
  static String statRealSub(int focused, int total) => '$focused trên $total phút của các buổi';
  static String statLeavesSub(double diff) => diff == 0
      ? 'Bằng tuần trước'
      : diff < 0
      ? 'Ít hơn tuần trước ${_dec(diff.abs())}'
      : 'Nhiều hơn tuần trước ${_dec(diff)}';
  static const String statLeavesNoPrev = 'Chưa có tuần trước để so';
  static String statStreak(int days) => 'Chuỗi $days ngày';
  static const String unitMinutes = 'phút';
  static const String unitPercent = '%';
  static const String unitPerHour = 'lần/giờ';
  static const String unitTasks = 'việc';
  static const String goldenTitle = 'Giờ vàng của bạn';
  static String goldenSub(String best) => 'Ô càng đậm là bạn càng tập trung. Tốt nhất: $best.';
  static const String goldenEmpty = 'Chưa có phiên nào trong khoảng này.';
  static const String barsTitleWeek = 'Phút tập trung theo ngày';
  static const String barsTitleTerm = 'Phút tập trung theo tuần';
  static String barsBest(String day) => '$day là ngày tốt nhất.';
  static String barsBestWeek(String week) => '$week là tuần tốt nhất.';
  static const String choicesTitle = 'Sau khi bị nhắc, bạn chọn gì';
  static const String choiceStudy = 'Quay lại học';
  static const String choiceReel = 'Xem 1 clip';

  // Dizzy's return
  static const String returnLabel = 'Dizzy đón bạn quay lại';
  static String returnTitle(String away) => 'Bạn đi mất $away';
  static String returnSub(String left) => 'Đồng hồ Focus vẫn chạy, còn $left.';
  static const String returnReels = 'Xem reels lấy động lực';
  static const String returnStudy = 'Quay lại học';
  static const String clipTitle = 'Một clip, rồi học tiếp';
  static const String clipPaused = 'Đồng hồ Focus tạm dừng trong lúc bạn xem.';
  static const String clipLoading = 'Đang tải clip';
  static const String clipFailed = 'Clip này chưa mở được. Bạn quay lại học nhé.';
  static const String clipPlay = 'Phát clip';
  static const String clipPause = 'Dừng clip';

  // While away
  static const String notifyTitle = 'Dizzy vẫn ở đây nè';
  static const String notifyBody = 'Buổi Focus của bạn vẫn đang chạy.';

  // Settings: the away notification
  static const String awayCardTitle = 'Khi bạn rời tab Focus';
  static const String awayCardBody =
      'Tên và biểu tượng tab luôn đổi. Nếu muốn, DisGret gửi thêm một thông báo của trình duyệt '
      'sau 2 phút, chỉ một lần mỗi lần bạn rời đi.';
  static const String awayNotifyAllow = 'Cho phép thông báo';
  static const String awayNotifyOff = 'Tắt thông báo';
  static const String awayNotifyIsOn = 'Thông báo đang bật.';
  static const String awayNotifyIsOff = 'Thông báo đang tắt.';
  static const String awayNotifyDenied =
      'Trình duyệt đang chặn thông báo. Bạn mở lại trong phần cài đặt trang web của trình duyệt.';
  static const String awayNotifyUnsupported = 'Trình duyệt này không có thông báo.';
  static const String awayPrivacy =
      'Nhật ký rời tab chỉ nằm trên trình duyệt này. DisGret không biết bạn đã mở trang nào.';
  static String times(int n) => '$n lần';
  static String choicesAvg(String time) => 'Quay lại trung bình sau $time.';
  static const String choicesEmpty =
      'Chưa có lần nhắc nào. Khi Dizzy nhắc bạn và bạn chọn, kết quả hiện ở đây.';
  static const String plannedTitle = 'Buổi học tuần này so với kế hoạch';
  static String sessionsOf(int done, int planned) => '$done/$planned buổi';
  static const String plannedFoot = 'Mỗi buổi là một phiên Focus bạn gắn với môn đó.';
  static const String plannedEmpty = 'Chưa có môn nào. Môn học kỳ hiện ở đây khi bạn đặt mục tiêu.';
  static const String termNone = 'Chưa có học kỳ đang mở, nên đang hiện tuần này.';

  // ---- Notebook ----
  static const String notebookTitle = 'Sổ theo dõi';
  static String notebookEyebrow(int month) => 'Tháng $month, tick xong là tự điền vào sổ';
  static const String habitsDaily = 'Việc hằng ngày';
  static const String doneColumn = 'Xong';
  static const String legendDone = 'Đã làm';
  static const String legendMissed = 'Bỏ lỡ';
  static const String legendToday = 'Hôm nay, chưa xong';
  static const String legendRest = 'Nghỉ phép';
  static const String notebookLink = 'Xem trong Sổ theo dõi';
  static const String monthEmpty = 'Tháng này không có việc nào theo lịch.';
  static const String monthKeys = 'Phím mũi tên trái, phải cũng đổi tháng';
  static String notebookMonth(int month, int year) => 'Tháng $month/$year';
  static const String monthPrevious = 'Trước';
  static const String monthNext = 'Sau';
  static const String monthPreviousLabel = 'Tháng trước';
  static const String monthNextLabel = 'Tháng sau';
  static const String tickHint = 'Bấm ô hôm nay hoặc hôm qua để tick';
  static const String lockedOld = 'Chỉ tick được hôm nay và hôm qua';
  static const String lockedRest = 'Ngày nghỉ phép, không cần tick';
  static const String lockedFocus = 'Đã đủ phút Focus nên tự tick';
  static const String cellDone = 'đã làm';
  static const String cellMissed = 'bỏ lỡ';
  static const String cellPending = 'chưa xong';
  static const String cellRest = 'nghỉ phép';
  static const String cellNone = 'không có lịch';
  static String cell(String habit, String day, String state) => '$habit, ngày $day: $state';
  static const String noSession = 'Không có phiên';
  static const String noRating = 'Không đánh giá';
  static const String feelingGaps =
      'Ngày không có đánh giá để trống trên biểu đồ, đường không nối qua.';
  static const String notebookEmptyTitle = 'Sổ còn trống';
  static const String notebookEmptyBody = 'Thêm việc ở Trang chủ, tick xong là tự điền vào sổ.';
  static const String minutesChartTitle = 'Phút tập trung mỗi ngày';
  static String minutesChartSub(int month, int reached, int days) =>
      'Tháng $month, $reached trên $days ngày đạt mục tiêu';
  static String goalLabel(int minutes) => 'Mục tiêu $minutes phút';
  static String untilNow(int minutes) => '$minutes đến giờ';
  static const String feelingChartTitle = 'Cảm giác sau phiên học';
  static const String feelingChartSub = 'Bạn tự chọn sau mỗi phiên, lấy trung bình theo ngày';
  static String leftTimes(int n) => 'Hôm đó rời Focus $n lần';
  static const String viewChart = 'Biểu đồ';
  static const String viewTable = 'Bảng';
  static const String tableDay = 'Ngày';
  static const String tableMinutes = 'Phút';
  static const String tableFeeling = 'Cảm giác';
  static const String chartEmpty = 'Chưa có số liệu trong tháng này.';

  // ---- Shop ----
  static const String shopTitle = 'Cửa hàng';
  static const String shopEyebrow =
      'Mua bằng ngọc trai. Bỏ phiên hay xao nhãng không làm mất đồ đã mua.';
  static const String shopBalanceLabel = 'ngọc trai của bạn';
  static const String shopHow = 'Cách kiếm ngọc trai';
  static const String shopSeas = 'Môi trường';
  static const String shopSeasNote = 'Chữ và nút luôn nằm trên nền kính nên đọc rõ ở mọi nền.';
  static const String shopItems = 'Đồ cho Dizzy';
  static const String shopItemsNote = 'Đồ đã mua dùng lại được với mọi màu và mọi môi trường.';
  static const String shopMascots = 'Linh vật Dizzy';
  static const String shopMascotsNote =
      'Một nhân vật, bốn biểu cảm, mỗi biểu cảm gắn với một lúc cụ thể trong app.';
  static const String shopColours = 'Màu Dizzy';
  static const String shopColoursNote = 'Màu mới cần thêm hình vẽ, chưa có trong bản này.';
  static const String shopSoon = 'Sắp có';
  static const String inUse = 'Đang dùng';
  static const String use = 'Dùng';
  static const String owned = 'Đã có';
  static String unlockPearls(int price) => 'Mở khoá';
  static String lockedPearls(int price) => '$price ngọc trai';
  static String missing(int n) => 'Còn thiếu $n ngọc trai';
  static String lockedStreak(int days) => 'Mở khi chuỗi $days ngày';
  static const String lockedPremium = 'Chưa mở';
  static String buyLabel(String name, int price) => 'Mua $name, $price ngọc trai';
  static String useLabel(String name) => 'Dùng $name';
  static String takeOffLabel(String name) => 'Tháo $name';
  static String bought(String name) => 'Đã mua $name';
  static const String dizzyFaces = 'Bốn biểu cảm của Dizzy';
  static const List<(String, String, String)> mascotFaces = [
    ('Tập trung', 'Ngồi cạnh bạn trong phiên Focus.', 'calm'),
    ('Nhắc nhở', 'Khi bạn quay lại sau lúc rời tab.', 'surprised'),
    ('Ăn mừng', 'Khi bạn quay lại hoặc xong việc.', 'cheer'),
    ('Nghỉ ngơi', 'Khi nghỉ có chủ đích.', 'sleep'),
  ];

  // How pearls are earned (sheet).
  static const String howTitle = 'Cách kiếm ngọc trai';
  static const String howClose = 'Đóng';
  static const List<String> howLines = [
    'Mỗi 5 phút tập trung trong một phiên Focus được 1 ngọc trai.',
    'Điểm cuối kỳ đạt mục tiêu: 30 ngọc trai; gần đạt thì 15.',
    'Học đều theo kế hoạch của môn: thêm 10 ngọc trai.',
    'Xao nhãng không bao giờ trừ ngọc trai, và đồ đã mua không mất.',
  ];

  static String _dec(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
}
