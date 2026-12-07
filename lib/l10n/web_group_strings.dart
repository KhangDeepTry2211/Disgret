// 6.4 UI strings of the web's study groups (spec 038 phase 6, ADR-0025).

class WebGroups {
  WebGroups._();

  static const String title = 'Nhóm';
  static const String friendsTab = 'Bạn bè';
  static const List<String> segments = [friendsTab, title];
  static const String intro =
      'Nhóm học không có tin nhắn và không đăng ảnh: quản trị viên treo thành tựu, thành viên săn.';
  static const String mine = 'Nhóm của bạn';
  static const String none = 'Bạn chưa vào nhóm nào.';
  static const String create = 'Tạo nhóm';
  static const String invites = 'Lời mời vào nhóm';
  static const String acceptInvite = 'Vào nhóm';
  static const String invitesFailed = 'Chưa xem được lời mời vào nhóm.';
  static const String declineInvite = 'Bỏ qua';
  static const String linkField = 'Dán đường dẫn mời';
  static const String linkJoin = 'Vào bằng đường dẫn';
  static const String joinTitle = 'Vào nhóm bằng đường dẫn';
  static const String joinBody =
      'Thành viên trong nhóm sẽ thấy tên chia sẻ của bạn. $friendsSeeGroups Bạn rời nhóm bất cứ '
      'lúc nào.';
  static const String friendsSeeGroups =
      'Bạn bè của bạn thấy tên nhóm, danh hiệu và vật phẩm trên trang cá nhân của bạn, không '
      'thấy điểm hay ảnh bảng điểm.';
  static const String joinRefused =
      'Không vào được: đường dẫn đã đổi, nhóm chỉ nhận lời mời, hoặc nhóm đã đủ 150 người.';
  static const String joined = 'Bạn đã ở trong nhóm.';
  static const String openGroups = 'Về danh sách nhóm';
  static const String loading = 'Đang tải…';
  static const String gone = 'Không xem được nhóm này. Bạn đã rời, hoặc nhóm không còn.';
  static String members(int count) => '$count thành viên';

  // Create.
  static const String createTitle = 'Tạo nhóm';
  static const String createLead = 'Đặt thành tựu và vật phẩm để mọi người cùng cố gắng.';
  static const String info = 'Thông tin nhóm';
  static const String name = 'Tên nhóm';
  static const String color = 'Màu nhóm';
  static const List<String> colors = ['Xanh dương', 'Xanh lá', 'Hồng', 'Cam', 'Tím'];
  static const String whoJoins = 'Ai vào được';
  static const List<String> joinModes = ['Chỉ khi được mời', 'Có đường dẫn'];
  static const String createRules =
      'Bạn là quản trị viên đầu tiên. Cần ít nhất 2 quản trị viên trước khi có người gửi minh '
      'chứng, tối đa 5. Không ai duyệt được thành tựu của chính mình.';
  static const String achievements = 'Thành tựu và vật phẩm';
  static const String addAchievement = 'Thêm thành tựu';
  static const String removeAchievement = 'Bỏ thành tựu';
  static const String achievementTitle = 'Tên thành tựu';
  static const String type = 'Cách đạt';
  static const List<String> types = ['Số môn đạt điểm', 'Điểm trung bình', 'Qua hết các môn'];
  static const String countField = 'Số môn';
  static const String gradeField = 'Từ điểm';
  static const String avgField = 'Trung bình từ';
  static const String item = 'Vật phẩm';
  static const String preview = 'Xem trước';
  static const String previewNote = 'Chỉ thành viên đạt danh hiệu mới đeo được.';
  static const String badName = 'Nhập tên nhóm, tối đa 40 ký tự.';
  static const String badAchievement = 'Có thành tựu thiếu tên hoặc số chưa hợp lệ.';
  static const String save = 'Lưu';

  static const Map<String, String> items = {
    'bow': 'Nơ',
    'glasses': 'Kính tròn',
    'cap': 'Mũ cử nhân',
    'headphones': 'Tai nghe',
  };

  static String ruleCount(String count, String grade) =>
      'Có từ $count môn đạt $grade điểm trở lên.';
  static String ruleAvg(String average) => 'Điểm trung bình theo tín chỉ từ $average trở lên.';
  static String ruleAllPass(String pass) => 'Mọi môn đã nhập đều từ $pass điểm trở lên.';

  // Group page.
  static const String hanging = 'Thành tựu đang treo';
  static const String hangingNote =
      'Quản trị viên đặt sẵn. Thành viên chỉ săn, không tự thêm hay sửa.';
  static const String noAchievements = 'Nhóm chưa treo thành tựu nào.';
  static const String howTitle = 'Cách nhận danh hiệu';
  static const List<String> how = [
    'Nhập điểm các môn của bạn.',
    'Gửi ảnh bảng điểm đã che tên và mã số.',
    'Một quản trị viên khác duyệt.',
    'Nhận vật phẩm. Danh hiệu hiện ở trang cá nhân của bạn.',
  ];
  static const String howNote = 'Ảnh bảng điểm chỉ quản trị viên xem và bị xoá khi duyệt xong.';
  static const String visualMatch =
      'Quản trị viên chỉ đối chiếu bằng mắt: được duyệt không phải là bằng chứng điểm là thật.';
  static const String recent = 'Mới nhận danh hiệu';
  static const String recentNone = 'Chưa có ai nhận danh hiệu.';
  static String recentLine(String name, String title) => '$name nhận danh hiệu $title';
  static String itemLine(String item) => 'Vật phẩm: $item';
  static const String queue = 'Chờ duyệt';
  static const String queueOnly = 'Chỉ quản trị viên thấy';
  static const String queueNone = 'Không có ai đang chờ.';
  static const String review = 'Xem và duyệt';
  static const String needAdmins = 'Nhóm cần ít nhất 2 quản trị viên thì mới gửi được minh chứng.';
  static const String claim = 'Gửi minh chứng';
  static const String pending = 'Đang chờ duyệt';
  static const String withdraw = 'Rút lại';
  static const String withdrawTitle = 'Rút minh chứng?';
  static const String withdrawBody = 'Ảnh bảng điểm bị xoá ngay. Bạn gửi lại được sau.';
  static String got(String date) => 'Đã nhận ngày $date';
  static const String resend = 'Gửi lại';
  static String rejected(String reason) => 'Bị từ chối: $reason';
  static const Map<String, String> reasons = {
    'unclear': 'Ảnh không rõ',
    'mismatch': 'Điểm không khớp',
    'missing_subject': 'Thiếu môn',
    'uncovered': 'Chưa che hết thông tin',
    'expired': 'Quá 14 ngày chưa ai duyệt',
  };

  // Admin tools.
  static const String invite = 'Mời bạn';
  static const String inviteTitle = 'Mời vào nhóm';
  static const String inviteField = 'Tên người dùng';
  static const String inviteSend = 'Gửi lời mời';
  static const String inviteSent = 'Đã mời. Lời mời hiện trong mục Nhóm của bạn ấy.';
  static const String inviteNotFound = 'Không tìm thấy tên người dùng này.';
  static const String inviteRefused = 'Không mời được người này.';
  static const String linkIs = 'Ai có đường dẫn này đều vào được nhóm:';
  static const String copyLink = 'Sao chép đường dẫn';
  static const String copied = 'Đã sao chép đường dẫn.';
  static const String manage = 'Thành viên và quản trị viên';
  static const String admin = 'Quản trị viên';
  static const String makeAdmin = 'Cho làm quản trị viên';
  static const String stepDown = 'Thôi làm quản trị viên';
  static const String addAchievementTitle = 'Treo thành tựu mới';
  static const String deleteAchievementTitle = 'Gỡ thành tựu?';
  static const String deleteAchievementBody =
      'Danh hiệu đã trao vẫn còn. Minh chứng đang chờ cho thành tựu này sẽ bị đóng và xoá ảnh.';
  static const String editAchievement = 'Sửa';
  static const String deleteAchievement = 'Gỡ';
  static const String leave = 'Rời nhóm';
  static const String leaveBody =
      'Bạn không xem được nhóm nữa, minh chứng chưa duyệt bị xoá. Danh hiệu đã nhận vẫn ở trang cá nhân của bạn.';
  static const String closeBody = 'Bạn là người cuối cùng: rời nhóm sẽ xoá nhóm.';
  static const String needAnotherAdmin =
      'Bạn là quản trị viên duy nhất. Hãy cho một thành viên làm quản trị viên trước khi rời.';
  static const String full = 'Nhóm đã đủ 5 quản trị viên.';

  // Claim.
  static const String claimTitle = 'Gửi minh chứng';
  static String claimFor(String achievement, String group) =>
      'Thành tựu: $achievement, nhóm $group';
  static const String step1 = '1. Nhập điểm các môn';
  static const String subject = 'Môn';
  static const String credits = 'Tín chỉ';
  static const String grade = 'Điểm';
  static const String addSubject = 'Thêm môn';
  static String removeSubject(int n) => 'Bỏ môn thứ $n';
  static const String average = 'Trung bình theo tín chỉ';
  static String unverified(String average) => '$average là kết quả bạn nhập, chưa được duyệt.';
  static const String meets = 'Điểm đã nhập đủ điều kiện.';
  static const String notYet = 'Chưa đủ điều kiện của thành tựu.';
  static String countedSoFar(int have, String need) => 'Mới có $have/$need môn đạt.';
  static const String badEntry = 'Mỗi môn cần tên, tín chỉ từ 1 đến 12 và điểm từ 0 đến 10.';
  static const String step2 = '2. Ảnh bảng điểm';
  static const String choosePhoto = 'Chọn ảnh bảng điểm';
  static const String otherPhoto = 'Chọn ảnh khác';
  static const String cover =
      'Phần đầu bảng điểm đã được che sẵn. Kéo trên ảnh để thêm vùng che; kéo vùng đen để dời, '
      'kéo ô vuông ở góc để đổi cỡ.';
  static const String addCover = 'Thêm vùng che';
  static const String removeCover = 'Bỏ vùng che cuối';
  static String covered(int n) => 'Đã che $n vùng.';
  static const String coverKeys =
      'Chọn một vùng rồi dùng phím mũi tên để dời, giữ Shift để đổi cỡ, phím Delete để bỏ.';
  static String coverName(int n) => 'Vùng che $n';
  static const String confirmCovered = 'Mình đã che tên và mã số sinh viên';
  static const String checkPhoto = 'Xem lại ảnh trước khi gửi';
  static const String preparing = 'Đang chuẩn bị ảnh…';
  static const String previewTitle = 'Ảnh sẽ được gửi';
  static const String previewLead =
      'Đây đúng là ảnh quản trị viên sẽ thấy. Phóng to để kiểm tra, rồi xác nhận từng vùng che.';
  static String confirmArea(int n) => 'Vùng $n đã che đúng chỗ';
  static const String stillVisible =
      'Còn thấy tên, mã số sinh viên, lớp hay ngày sinh? Hãy quay lại che thêm.';
  static const String backToCover = 'Quay lại che thêm';
  static const String actualSize = 'Cỡ thật';
  static const String fitScreen = 'Vừa khung';
  static const String coverMore =
      'Ảnh trước chưa che hết thông tin và đã bị xoá. Hãy che thêm tên, mã số sinh viên, lớp, '
      'ngày sinh rồi gửi lại.';
  static String whoSees(String days) =>
      'Chỉ quản trị viên của nhóm (không phải bạn) xem được ảnh này, cùng điểm đã nhập. Ảnh bị '
      'xoá khi duyệt xong, khi bạn rút lại, hoặc sau $days ngày.';
  static const String send = 'Gửi cho quản trị viên';
  static const String sending = 'Đang gửi…';
  static const String sent = 'Đã gửi. Đang chờ duyệt.';
  static const String failed = 'Chưa gửi được. Kiểm tra mạng rồi thử lại.';

  // Review.
  static String reviewTitle(String name) => '$name xin danh hiệu';
  static const String proofPhoto = 'Ảnh bảng điểm';
  static const String proofMissing = 'Không có ảnh: người gửi đã rút, hoặc đã được xử lý.';
  static String entered(String name) => '$name đã nhập';
  static const String matches = 'Điểm trong ảnh khớp với điểm đã nhập';
  static const String ifReject = 'Nếu từ chối, chọn lý do';
  static const String approve = 'Duyệt';
  static const String reject = 'Từ chối';
  static const String approved = 'Đã duyệt. Ảnh đã bị xoá.';
  static const String rejectedDone = 'Đã từ chối. Ảnh đã bị xoá.';
  static const String deletedAfter = 'Ảnh bị xoá ngay sau khi bạn xử lý.';

  // Profile.
  static const String profileTitle = 'Trang cá nhân';
  static const String groupsAndTitles = 'Nhóm và danh hiệu';
  static const String friendsSee = 'Hiện ở hồ sơ của bạn, bạn bè đều thấy';
  static const String neverGrades = 'Điểm số và ảnh bảng điểm không bao giờ hiện ở đây.';
  static const String statStreak = 'ngày liên tục';
  static const String statMinutes = 'phút hôm nay';
  static const String statGroups = 'nhóm';
  static const String todayPhotos = 'Ảnh hôm nay';
  static const String noPhotos = 'Hôm nay chưa có ảnh.';
  static String memberSince(int month) => 'Thành viên từ tháng $month';
  static const String unnamedGroup = 'Nhóm học';
  static const String viewProfile = 'Xem trang cá nhân';
  static String profileOf(String name) => 'Trang của $name';
  static const String notFriend = 'Bạn chỉ xem được trang của bạn bè.';
  static const String friendNoGroups = 'Bạn ấy chưa vào nhóm nào.';
  static const String noTitles = 'Chưa có danh hiệu trong nhóm này.';
  static const String wearing = 'Đang đeo';
  static const String notWearing = 'Chưa đeo';
  static String wear(String item) => 'Đeo $item';
  static String takeOff(String item) => 'Tháo $item';
  static const String settings = 'Cài đặt';
  static const String needsAccount = 'Nhóm dành cho tài khoản: đăng nhập để tạo hoặc vào nhóm.';

  // Moments.
  static String awardOf(String name) => '$name nhận danh hiệu';
  static String awardLabel(String name, String title) => 'Thẻ danh hiệu của $name: $title';
  static String awardGroup(String group) => 'Trong nhóm $group';
  static String endCount(int count, {required bool more}) =>
      'Hôm nay bạn bè có ${more ? 'hơn ' : ''}$count khoảnh khắc';
}
