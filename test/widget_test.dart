// Kiểm thử giao diện: onboarding, Hôm nay, màn Thói quen, Cài đặt và vòng chính.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/habit_log.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_log_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/habit_check_ring.dart';
import 'package:focus_app/widgets/progress_ring.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Goal _goal = Goal(id: 'g1', title: 'Đạt điểm A', reason: 'Để xin thực tập');
const Habit _habit = Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 25);

Future<void> _pumpApp(WidgetTester tester, {Size size = smallPhone}) => pumpApp(tester, size: size);

Future<void> _tap(WidgetTester tester, Finder finder) => tapAndSettle(tester, finder);

/// Bấm một mục trong màn Cài đặt: danh sách dài nên trên màn nhỏ phải cuộn tới trước.
Future<void> _tapSettingsItem(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(find.text(label), 200);
  await _tap(tester, find.text(label));
}

/// Vòng tick của thói quen đầu tiên đang hiện trên màn hình.
Finder get _ring => find.byType(HabitCheckRing).first;

bool _isTicked(WidgetTester tester) => tester.widget<HabitCheckRing>(_ring).done;

/// Ô tên trên màn "Tạo thói quen" (chưa nhập gì nên còn chữ gợi ý).
final Finder _habitNameField = find.widgetWithText(TextFormField, 'Ví dụ: Ôn bài');

/// Gõ tên rồi bỏ con trỏ khỏi ô: ô đang có con trỏ sẽ tự kéo trang cuộn về chỗ nó mỗi khi
/// bố cục thay đổi, làm các lần cuộn xuống phía dưới bị cuộn ngược lại.
Future<void> _typeHabitName(WidgetTester tester, String name) async {
  await tester.enterText(_habitNameField, name);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Điền màn "Tạo thói quen" rồi bấm Lưu. [setMinutes] dùng để chọn số phút.
Future<void> _createHabitInForm(
  WidgetTester tester,
  String name, {
  Future<void> Function()? setMinutes,
}) async {
  expect(find.text('Tạo thói quen'), findsOneWidget);
  await _typeHabitName(tester, name);
  if (setMinutes != null) await setMinutes();
  await _tap(tester, find.text('Lưu'));
}

/// Mở menu ⋮ của tab Thói quen rồi chọn một mục ("Thêm mục tiêu", "Quản lý mục tiêu").
Future<void> _habitsMenu(WidgetTester tester, String item) async {
  await _tap(tester, find.byTooltip('Tuỳ chọn'));
  await _tap(tester, find.text(item));
}

/// Giữ lâu thẻ thói quen ở tab "Hôm nay" rồi chọn một mục trong menu.
Future<void> _cardMenu(WidgetTester tester, String habitName, String item) async {
  await tester.longPress(find.text(habitName).last);
  await tester.pumpAndSettle();
  await _tap(tester, find.widgetWithText(ListTile, item));
}

Future<void> _enterField(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextFormField, label), text);
  await tester.pump();
}

/// From the first page to the first quiz question: no name, the reel length kept.
Future<void> _skipToQuiz(WidgetTester tester) async {
  await _tap(tester, find.text('Tiếp tục')); // Tên gọi (spec 007), left empty.
  await _tap(tester, find.text('Tiếp tục')); // Độ dài reel.
}

/// Trả lời 7 câu quiz của onboarding: "sự nghiệp" rồi "chứng minh bản thân" (spec 015).
Future<void> _answerQuiz(WidgetTester tester) => answerCoreQuiz(tester);

Future<void> _completeOnboarding() => ProfileRepository().completeOnboarding(
  const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
);

/// Người dùng đã qua onboarding, có sẵn 1 mục tiêu và 1 thói quen.
Future<void> _seedGoalAndHabit() async {
  await _completeOnboarding();
  await GoalRepository().save(_goal);
  await HabitRepository().save(_habit);
}

Future<void> _addFocusLog(int minutes) => HabitLogRepository().save(
  HabitLog(
    id: 'focus_test',
    habitId: _habit.id,
    date: DateTime.now(),
    source: HabitLogSource.focus,
    minutes: minutes,
  ),
);

void main() {
  setUpAll(() {
    // Môi trường test không có mạng nên không tải font.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
  });

  tearDown(() async {
    await Hive.close();
  });

  group('Onboarding', () {
    testWidgets('Lần đầu mở app: giới thiệu, quiz 7 câu, nhập mục tiêu rồi vào Hôm nay', (
      tester,
    ) async {
      await _pumpApp(tester);

      // The story pages are gone (spec 022): Gret asks the name first.
      expect(find.text('Bạn muốn Gret gọi bạn là gì?'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsNothing);

      await _skipToQuiz(tester);
      expect(find.text('Câu 1/7'), findsOneWidget);
      expect(find.text('Điều gì khiến bạn muốn cố gắng nhất?'), findsOneWidget);

      await _answerQuiz(tester);
      expect(find.text('App nào hay kéo bạn đi nhất?'), findsOneWidget);
      await _tap(tester, find.text('Tiếp tục'));
      expect(find.text('Mục tiêu đầu tiên của bạn'), findsOneWidget);

      // Để trống thì báo lỗi và chưa lưu gì.
      await _tap(tester, find.text('Vào DisGret'));
      expect(find.text('Hãy đặt tên cho mục tiêu'), findsOneWidget);
      expect(find.text('Hãy ghi lại lý do của bạn'), findsOneWidget);
      expect(find.text('Hãy đặt tên cho thói quen'), findsOneWidget);
      expect(GoalRepository().getAll(), isEmpty);
      expect(ProfileRepository().isOnboardingDone, isFalse);

      await _enterField(tester, 'Tên mục tiêu', 'Qua môn Toán');
      await _enterField(tester, 'Vì sao bạn muốn điều này?', 'Để ra trường đúng hạn');
      await _enterField(tester, 'Tên thói quen', 'Làm đề');
      await _tap(tester, find.text('15 phút'));
      await _tap(tester, find.text('Vào DisGret'));

      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(find.text('Qua môn Toán'), findsOneWidget);
      expect(find.text('Làm đề'), findsOneWidget);
      expect(find.text('15 phút'), findsOneWidget);

      // Đã lưu thật xuống Hive, động lực là 2 loại điểm cao nhất của quiz.
      expect(GoalRepository().getAll().single.title, 'Qua môn Toán');
      expect(HabitRepository().getAll().single.minMinutesPerDay, 15);
      // Kept on the phone for the daily goal (spec 038); not synced.
      expect(ProfileRepository().dailyMinutesGoal, 15);
      expect(ProfileRepository().profile?.motivationTypes, [
        MotivationType.career,
        MotivationType.proveYourself,
      ]);
      expect(ProfileRepository().isOnboardingDone, isTrue);
    });

    testWidgets('Quay lại câu trước thấy đáp án đã chọn, đổi đáp án thì tính theo đáp án mới', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _skipToQuiz(tester);
      await _tap(tester, find.text('Có thu nhập tốt, không phải lo chuyện tiền'));
      expect(find.text('Câu 2/7'), findsOneWidget);

      await _tap(tester, find.text('Quay lại'));
      expect(find.text('Câu 1/7'), findsOneWidget);
      expect(find.byIcon(AppIcons.check), findsOneWidget);

      await _tap(tester, find.text('Được tự quyết định cuộc sống của mình'));
      await _tap(tester, find.text('Làm việc ở đâu, lúc nào là do mình chọn'));
      for (var i = 0; i < 5; i++) {
        await skipQuizQuestion(tester);
      }
      await _tap(tester, find.text('Tiếp tục'));

      await _enterField(tester, 'Tên mục tiêu', 'A');
      await _enterField(tester, 'Vì sao bạn muốn điều này?', 'B');
      await _enterField(tester, 'Tên thói quen', 'C');
      await _tap(tester, find.text('Vào DisGret'));

      expect(ProfileRepository().profile?.motivationTypes, [MotivationType.freedom]);
    });

    testWidgets('Ở bước cuối, nút Back quay lại trang trước và giữ nguyên chữ đã nhập', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _skipToQuiz(tester);
      await _answerQuiz(tester);
      await _tap(tester, find.text('Tiếp tục'));
      await _enterField(tester, 'Tên mục tiêu', 'Giữ lại');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('App nào hay kéo bạn đi nhất?'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Câu 7/7'), findsOneWidget);

      await skipQuizQuestion(tester);
      await _tap(tester, find.text('Tiếp tục'));
      expect(find.text('Giữ lại'), findsOneWidget);
    });

    testWidgets('Xem lại onboarding khi đã có mục tiêu thì không hỏi lại và không tạo trùng', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await _pumpApp(tester);

      await _tap(tester, find.byTooltip('Cài đặt'));
      await _tapSettingsItem(tester, 'Xem lại màn giới thiệu');
      await _skipToQuiz(tester);
      await _answerQuiz(tester);
      // Đã có mục tiêu: trang chọn app là trang cuối, không hỏi lại mục tiêu.
      expect(find.text('Mục tiêu đầu tiên của bạn'), findsNothing);
      await _tap(tester, find.text('Vào DisGret'));

      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(GoalRepository().getAll(), hasLength(1));
      expect(ProfileRepository().dailyMinutesGoal, isNull, reason: 'no goal was asked again');
      expect(ProfileRepository().profile?.motivationTypes, [
        MotivationType.career,
        MotivationType.proveYourself,
      ]);
    });
  });

  group('Làm lại quiz động lực', () {
    testWidgets('Mở từ Cài đặt, làm xong thì hồ sơ đổi ngay và giữ độ dài reel', (tester) async {
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.money], preferredReelLength: 60),
      );
      await _pumpApp(tester);
      await _tap(tester, find.byTooltip('Cài đặt'));
      expect(find.widgetWithText(Chip, 'Tiền bạc'), findsOneWidget);

      await _tap(tester, find.text('Làm lại quiz động lực'));
      expect(find.text('Câu 1/11'), findsOneWidget);
      await answerFullQuiz(tester);

      expect(find.text('Cài đặt'), findsOneWidget);
      // Hàng chip nằm đầu danh sách, có thể đã bị cuộn khỏi màn lúc bấm nút làm lại quiz.
      await tester.scrollUntilVisible(find.widgetWithText(Chip, 'Sự nghiệp'), -200);
      expect(find.widgetWithText(Chip, 'Tiền bạc'), findsNothing);
      expect(find.widgetWithText(Chip, 'Sự nghiệp'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Chứng minh bản thân'), findsOneWidget);
      expect(find.text('Động lực chính của bạn: Sự nghiệp, Chứng minh bản thân'), findsOneWidget);

      final saved = ProfileRepository().profile;
      expect(saved?.motivationTypes, [MotivationType.career, MotivationType.proveYourself]);
      expect(saved?.preferredReelLength, 60);
    });

    testWidgets('Nút quay lại về câu trước; ở câu đầu thì thoát và không đổi hồ sơ', (
      tester,
    ) async {
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.money], preferredReelLength: 30),
      );
      await _pumpApp(tester);
      await _tap(tester, find.byTooltip('Cài đặt'));
      await _tap(tester, find.text('Làm lại quiz động lực'));
      await _tap(tester, find.text('Có công việc mình thật sự muốn làm'));
      expect(find.text('Câu 2/11'), findsOneWidget);

      await _tap(tester, find.byTooltip('Quay lại'));
      expect(find.text('Câu 1/11'), findsOneWidget);

      await _tap(tester, find.byTooltip('Quay lại'));
      expect(find.text('Cài đặt'), findsOneWidget);
      expect(ProfileRepository().profile?.motivationTypes, [MotivationType.money]);
    });
  });

  group('Giúp app hiểu bạn hơn (spec 015)', () {
    testWidgets('Extra part: 4 questions merged into the profile, summary shows formats and tone', (
      tester,
    ) async {
      await ProfileRepository().completeOnboarding(
        const UserProfile(
          motivationTypes: [MotivationType.money],
          preferredReelLength: 45,
          quizAnswers: {
            'q5': ['q5.story'],
          },
        ),
      );
      await _pumpApp(tester);
      await _tap(tester, find.byTooltip('Cài đặt'));
      await _tapSettingsItem(tester, 'Giúp app hiểu bạn hơn');
      expect(find.text('Câu 1/4'), findsOneWidget);

      await _tap(tester, find.text('Tò mò muốn hiểu cho bằng được')); // q3 growth
      await _tap(tester, find.text('Cảm giác hiểu được điều khó')); // q4 growth
      expect(find.text('Không quan trọng'), findsOneWidget, reason: 'q6 has its own skip text');
      await skipQuizQuestion(tester); // q6
      await _tap(tester, find.text('60 giây: nhạc dồn dập + "Không ai học thay bạn"')); // q8

      expect(find.text('Đã cập nhật hồ sơ, reel sẽ hợp với bạn hơn'), findsOneWidget);
      final saved = ProfileRepository().profile!;
      expect(saved.motivationTypes, [MotivationType.growth, MotivationType.money]);
      expect(saved.quizAnswers.keys, containsAll(['q3', 'q4', 'q5', 'q8']));
      expect(saved.preferredReelLength, 45);

      await tester.scrollUntilVisible(find.text('Dạng video bạn thích'), -200);
      expect(find.widgetWithText(Chip, 'Câu chuyện, phim ngắn, hoạt hình'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Bùng nổ, hô hào'), findsOneWidget);
    });

    testWidgets('Multi choice: at most 2 cards, Tiếp only after a choice', (tester) async {
      await _pumpApp(tester);
      await _skipToQuiz(tester);
      await _tap(tester, find.text('Có công việc mình thật sự muốn làm'));
      await skipQuizQuestion(tester); // q2
      expect(find.text('Chọn tối đa 2'), findsOneWidget);
      final next = find.byKey(const ValueKey('quiz-next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);

      await _tap(tester, find.text('Phỏng vấn người nổi tiếng, người thành công'));
      await _tap(tester, find.text('Bài phát biểu truyền cảm hứng'));
      await _tap(tester, find.text('Mẹo học ngắn gọn, làm được ngay')); // ignored: limit 2
      expect(
        tester.getSemantics(find.text('Mẹo học ngắn gọn, làm được ngay')),
        isSemantics(isSelected: false),
      );
      await _tap(tester, next);
      expect(find.text('Câu 4/7'), findsOneWidget);
    });
  });

  group('Hôm nay', () {
    testWidgets('Chưa có mục tiêu: hiện màn trống, tạo xong mục tiêu và thói quen thì đổi ngay', (
      tester,
    ) async {
      await _completeOnboarding();
      await _pumpApp(tester);

      expect(find.text('Chưa có mục tiêu nào'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsNothing);

      await _tap(tester, find.text('Tạo mục tiêu đầu tiên'));
      await _enterField(tester, 'Tên mục tiêu', 'Mục tiêu mới tạo');
      await _enterField(tester, 'Vì sao bạn muốn điều này?', 'Vì thích');
      await _tap(tester, find.text('Lưu'));

      // Có mục tiêu nhưng chưa có thói quen: một lời mời thêm thói quen, chưa có nút bắt đầu.
      expect(find.text('Chưa có mục tiêu nào'), findsNothing);
      expect(find.text('Chưa có thói quen nào'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsNothing);

      await _tap(tester, find.text('Thêm thói quen'));
      await _createHabitInForm(tester, 'Thói quen mới tạo');

      expect(find.text('Mục tiêu mới tạo'), findsOneWidget);
      expect(find.text('Thói quen mới tạo'), findsOneWidget);
      expect(find.text('25 phút'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsOneWidget);
    });

    testWidgets('Các lần sau vào thẳng Hôm nay với dữ liệu thật', (tester) async {
      await _seedGoalAndHabit();
      await _pumpApp(tester);

      expect(find.text('Tiếp tục'), findsNothing);
      // Spec 025: the navy header has the title between two round buttons and no logo.
      expect(find.text('Hôm nay học gì?'), findsOneWidget);
      expect(find.bySemanticsLabel('Chuỗi 0 ngày học liên tiếp'), findsOneWidget);
      expect(find.text('Đạt điểm A'), findsOneWidget);
      expect(find.text('Ôn bài'), findsOneWidget);
      expect(find.text('25 phút'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsOneWidget);
      // Không còn danh sách thói quen hay điểm sức mạnh trên Hôm nay (FR-002).
      expect(find.byType(HabitCheckRing), findsNothing);
      expect(find.textContaining('Sức mạnh'), findsNothing);
    });

    testWidgets('Hiện câu bản sắc của mục tiêu', (tester) async {
      await _completeOnboarding();
      await GoalRepository().save(_goal.copyWith(identity: 'học đều mỗi ngày'));
      await HabitRepository().save(_habit);
      await _pumpApp(tester);

      expect(find.text('Tôi là người học đều mỗi ngày'), findsOneWidget);
    });

    testWidgets('Tick ở tab Thói quen thì Hôm nay cập nhật ngay; bỏ tick cũng vậy', (tester) async {
      await _seedGoalAndHabit();
      await _pumpApp(tester);
      expect(find.bySemanticsLabel('Chuỗi 0 ngày học liên tiếp'), findsOneWidget);

      await _tap(tester, find.text('Thói quen'));
      await _tap(tester, find.text('Ôn bài'));
      expect(find.text('Đã xong (1)'), findsOneWidget);
      final log = HabitLogRepository().getAll().single;
      expect(log.source, HabitLogSource.manual);
      expect(log.minutes, 25);

      // Mọi thói quen hôm nay đã xong: Hôm nay báo xong và chỉ còn nút phụ "Học thêm một phiên".
      await _tap(tester, find.text('Hôm nay'));
      expect(find.bySemanticsLabel('Chuỗi 1 ngày học liên tiếp'), findsOneWidget);
      expect(find.text('Hôm nay bạn đã xong hết!'), findsOneWidget);
      expect(find.text('Học thêm một phiên'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsNothing);

      await _tap(tester, find.text('Thói quen'));
      await _tap(tester, find.text('Ôn bài'));
      expect(HabitLogRepository().getAll(), isEmpty);

      await _tap(tester, find.text('Hôm nay'));
      expect(find.bySemanticsLabel('Chuỗi 0 ngày học liên tiếp'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsOneWidget);
    });
  });

  // Thẻ thói quen của Trang chủ cũ đã được cất (ADR-0004) nhưng vẫn được test trực tiếp.
  group('Tick "Hôm nay đã làm" (thẻ đã cất)', () {
    testWidgets('Tick thì lưu log manual đủ phút; bỏ tick thì xoá', (tester) async {
      await _seedGoalAndHabit();
      await pumpHabitCard(tester, _habit);
      expect(find.text('0/25 phút hôm nay'), findsOneWidget);

      await _tap(tester, _ring);
      expect(find.text('25/25 phút hôm nay'), findsOneWidget);
      final log = HabitLogRepository().getAll().single;
      expect(log.source, HabitLogSource.manual);
      expect(log.minutes, 25);

      await _tap(tester, _ring);
      expect(find.text('0/25 phút hôm nay'), findsOneWidget);
      expect(HabitLogRepository().getAll(), isEmpty);
    });

    testWidgets('Vòng tiến độ phút chạy đúng tỉ lệ', (tester) async {
      await _seedGoalAndHabit();
      await _addFocusLog(10);
      await pumpHabitCard(tester, _habit);

      // Đã học 10/25 phút nên vòng chạy 40%.
      expect(find.text('10/25 phút hôm nay'), findsOneWidget);
      final ring = tester.widget<ProgressRing>(
        find.descendant(of: _ring, matching: find.byType(ProgressRing)),
      );
      expect(ring.progress, closeTo(0.4, 0.001));
      expect(_isTicked(tester), isFalse);
    });

    testWidgets('Sau khi tick cho thêm ghi chú, không bắt buộc, sửa lại được', (tester) async {
      await _seedGoalAndHabit();
      await pumpHabitCard(tester, _habit);
      expect(find.text('Thêm ghi chú'), findsNothing);

      await _tap(tester, _ring);

      // Bỏ qua thì không có ghi chú nào được lưu.
      await _tap(tester, find.text('Thêm ghi chú'));
      await _tap(tester, find.text('Bỏ qua'));
      expect(HabitLogRepository().getAll().single.note, '');

      await _tap(tester, find.text('Thêm ghi chú'));
      await tester.enterText(find.byType(TextField), 'Làm xong chương 3');
      await _tap(tester, find.text('Lưu'));
      expect(find.text('Làm xong chương 3'), findsOneWidget);
      expect(HabitLogRepository().getAll().single.note, 'Làm xong chương 3');

      // Bỏ tick thì ghi chú biến mất cùng log.
      await _tap(tester, _ring);
      expect(find.text('Làm xong chương 3'), findsNothing);
    });

    testWidgets('Đủ phút từ phiên Focus: ô tick khoá lại để không xoá nhầm phút học thật', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await _addFocusLog(25);
      await pumpHabitCard(tester, _habit);

      final ring = tester.widget<HabitCheckRing>(_ring);
      expect(ring.done, isTrue);
      expect(ring.onTap, isNull);
      expect(ring.onLongPress, isNull);
      expect(find.text('Đã đủ phút từ phiên Focus'), findsOneWidget);
      expect(find.text('25/25 phút hôm nay'), findsOneWidget);
    });

    testWidgets('Focus chưa đủ phút: vẫn tick tay được, bỏ tick thì phút học vẫn còn', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await _addFocusLog(10);
      await pumpHabitCard(tester, _habit);
      expect(_isTicked(tester), isFalse);

      await _tap(tester, _ring);
      expect(find.text('25/25 phút hôm nay'), findsOneWidget);

      await _tap(tester, _ring);
      expect(find.text('10/25 phút hôm nay'), findsOneWidget);
      expect(HabitLogRepository().getAll().single.source, HabitLogSource.focus);
    });
  });

  group('Màn Thói quen', () {
    Future<void> openHabits(WidgetTester tester) async {
      await _pumpApp(tester);
      await _tap(tester, find.text('Thói quen'));
    }

    testWidgets('Nút + tạo mục tiêu; bỏ trống thì báo lỗi', (tester) async {
      await _completeOnboarding();
      await openHabits(tester);
      expect(find.text('Chưa có mục tiêu nào'), findsOneWidget);

      await _habitsMenu(tester, 'Thêm mục tiêu');
      expect(find.text('Mục tiêu mới'), findsOneWidget);
      await _tap(tester, find.text('Lưu'));
      expect(find.text('Hãy đặt tên cho mục tiêu'), findsOneWidget);
      expect(GoalRepository().getAll(), isEmpty);

      await _enterField(tester, 'Tên mục tiêu', 'Mục tiêu A');
      await _enterField(tester, 'Vì sao bạn muốn điều này?', 'Lý do A');
      await _tap(tester, find.text('Lưu'));

      expect(GoalRepository().getAll().single.reason, 'Lý do A');
      // Có mục tiêu nhưng chưa có thói quen: trạng thái trống mời tạo thói quen.
      expect(find.text('Chưa có thói quen nào'), findsOneWidget);
      await _habitsMenu(tester, 'Quản lý mục tiêu');
      expect(find.text('Mục tiêu A'), findsOneWidget);
      expect(find.text('Lý do A'), findsOneWidget);
    });

    testWidgets('Dòng báo lỗi biến mất ngay khi nhập lại, không cần bấm Lưu lần nữa', (
      tester,
    ) async {
      await _completeOnboarding();
      await openHabits(tester);
      await _habitsMenu(tester, 'Thêm mục tiêu');
      await _tap(tester, find.text('Lưu'));
      expect(find.text('Hãy đặt tên cho mục tiêu'), findsOneWidget);
      expect(find.text('Hãy ghi lại lý do của bạn'), findsOneWidget);

      await _enterField(tester, 'Tên mục tiêu', 'Đã nhập');
      await tester.pumpAndSettle();

      // Ô vừa nhập hết lỗi, ô chưa nhập vẫn giữ lỗi.
      expect(find.text('Hãy đặt tên cho mục tiêu'), findsNothing);
      expect(find.text('Hãy ghi lại lý do của bạn'), findsOneWidget);
    });

    testWidgets('Sửa mục tiêu hiện sẵn dữ liệu cũ và cập nhật cả Hôm nay', (tester) async {
      await _seedGoalAndHabit();
      await openHabits(tester);

      await _habitsMenu(tester, 'Quản lý mục tiêu');
      await _tap(tester, find.byTooltip('Tuỳ chọn mục tiêu'));
      await _tap(tester, find.text('Sửa'));
      expect(find.text('Sửa mục tiêu'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Đạt điểm A'), findsOneWidget);

      await _enterField(tester, 'Đạt điểm A', 'Đạt điểm A+');
      await _tap(tester, find.text('Lưu'));
      expect(find.text('Đạt điểm A+'), findsOneWidget);

      // Đóng danh sách mục tiêu rồi về Hôm nay.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await _tap(tester, find.widgetWithText(NavigationDestination, 'Hôm nay'));
      expect(find.text('Đạt điểm A+'), findsOneWidget);
    });

    testWidgets('Xoá mục tiêu: Huỷ thì giữ, xác nhận thì xoá cả thói quen, về màn trống', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await openHabits(tester);

      await _habitsMenu(tester, 'Quản lý mục tiêu');
      await _tap(tester, find.byTooltip('Tuỳ chọn mục tiêu'));
      await _tap(tester, find.text('Xoá'));
      expect(find.text('Xoá mục tiêu?'), findsOneWidget);
      await _tap(tester, find.text('Huỷ'));
      expect(find.text('Đạt điểm A'), findsOneWidget);
      expect(GoalRepository().getAll(), hasLength(1));

      await _tap(tester, find.byTooltip('Tuỳ chọn mục tiêu'));
      await _tap(tester, find.text('Xoá'));
      await _tap(tester, find.text('Xoá'));

      expect(find.text('Chưa có mục tiêu nào.'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có mục tiêu nào'), findsOneWidget);
      expect(GoalRepository().getAll(), isEmpty);
      expect(HabitRepository().getAll(), isEmpty);

      await _tap(tester, find.widgetWithText(NavigationDestination, 'Hôm nay'));
      expect(find.text('Tạo mục tiêu đầu tiên'), findsOneWidget);
    });

    testWidgets('Thêm thói quen bằng mức nhanh', (tester) async {
      await _completeOnboarding();
      await GoalRepository().save(_goal);
      await openHabits(tester);

      await _tap(tester, find.text('Tạo thói quen đầu tiên'));
      await _createHabitInForm(
        tester,
        'Đọc sách',
        setMinutes: () => _tap(tester, find.text('45 phút')),
      );

      expect(find.text('Đọc sách'), findsOneWidget);
      expect(HabitRepository().getAll().single.minMinutesPerDay, 45);
      expect(HabitRepository().getAll().single.goalId, _goal.id);
    });

    testWidgets('Tự nhập số phút: chặn giá trị sai, nhận giá trị đúng', (tester) async {
      await _completeOnboarding();
      await GoalRepository().save(_goal);
      await openHabits(tester);

      // Nút tròn "+" nổi mở màn Tạo thói quen.
      await _tap(tester, find.byTooltip('Tạo thói quen'));

      // Chưa có tên thì không lưu.
      await _tap(tester, find.text('Lưu'));
      expect(find.text('Hãy đặt tên cho thói quen'), findsOneWidget);
      expect(HabitRepository().getAll(), isEmpty);

      await _typeHabitName(tester, 'Chạy bộ');
      await _tap(tester, find.text('Tự nhập'));
      for (final invalid in ['', '0', '1441']) {
        await _enterField(tester, 'Số phút', invalid);
        await _tap(tester, find.text('Lưu'));
        expect(find.text('Nhập số phút từ 1 đến 1440'), findsOneWidget, reason: 'nhập "$invalid"');
        expect(HabitRepository().getAll(), isEmpty);
      }

      await _enterField(tester, 'Số phút', '37');
      await _tap(tester, find.text('Lưu'));
      expect(HabitRepository().getAll().single.minMinutesPerDay, 37);
      expect(find.text('Chạy bộ'), findsOneWidget);
    });

    testWidgets('Sửa thói quen có số phút tự nhập thì mở sẵn ô tự nhập', (tester) async {
      await _completeOnboarding();
      await GoalRepository().save(_goal);
      await HabitRepository().save(
        const Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 37),
      );
      await openHabits(tester);

      await _cardMenu(tester, 'Ôn bài', 'Sửa');
      expect(find.text('Sửa thói quen'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Ôn bài'), findsOneWidget);
      await tester.ensureVisible(find.widgetWithText(TextFormField, '37'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, '37'), findsOneWidget);

      await _tap(tester, find.text('15 phút'));
      await _tap(tester, find.text('Lưu'));
      expect(HabitRepository().getById('h1')?.minMinutesPerDay, 15);
    });

    testWidgets('Xoá thói quen: chọn "Xoá cả lịch sử" thì mất cả nhật ký', (tester) async {
      await _seedGoalAndHabit();
      await _addFocusLog(10);
      await openHabits(tester);

      await _cardMenu(tester, 'Ôn bài', 'Xoá');
      expect(find.text('Xoá thói quen này?'), findsOneWidget);
      await _tap(tester, find.text('Xoá cả lịch sử'));

      expect(find.text('Ôn bài'), findsNothing);
      expect(find.text('Chưa có thói quen nào'), findsOneWidget);
      expect(HabitRepository().getAll(), isEmpty);
      expect(HabitLogRepository().getAll(), isEmpty);
    });

    testWidgets('Xoá thói quen: chọn "Xoá nhưng giữ lịch sử" thì ẩn đi, nhật ký vẫn còn', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await _addFocusLog(10);
      await openHabits(tester);

      await _cardMenu(tester, 'Ôn bài', 'Xoá');
      await _tap(tester, find.text('Xoá nhưng giữ lịch sử'));

      expect(find.text('Ôn bài'), findsNothing);
      expect(HabitRepository().getById(_habit.id)?.archived, isTrue);
      expect(HabitLogRepository().getAll(), hasLength(1));
    });

    testWidgets('Đóng sheet xoá thì không xoá gì', (tester) async {
      await _seedGoalAndHabit();
      await openHabits(tester);

      await _cardMenu(tester, 'Ôn bài', 'Xoá');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Ôn bài'), findsOneWidget);
      expect(HabitRepository().getById(_habit.id)?.archived, isFalse);
    });

    testWidgets('Bottom sheet lấy bo góc và màu từ theme', (tester) async {
      await _completeOnboarding();
      await openHabits(tester);
      await _habitsMenu(tester, 'Thêm mục tiêu');

      final context = tester.element(find.text('Mục tiêu mới'));
      final sheetTheme = Theme.of(context).bottomSheetTheme;
      expect((sheetTheme.shape! as RoundedRectangleBorder).borderRadius, AppRadius.sheetTop);
      // Spec 026: sheets are opaque white in light mode (BuySheet board).
      expect(sheetTheme.modalBackgroundColor, AppColors.lightSheet);
    });
  });

  group('Cài đặt', () {
    testWidgets('Tạo dữ liệu mẫu: Hôm nay hiện ngay mục tiêu, streak 5 và thói quen tiếp theo', (
      tester,
    ) async {
      await _completeOnboarding();
      await _pumpApp(tester);
      expect(find.text('Tạo mục tiêu đầu tiên'), findsOneWidget);

      await _tap(tester, find.byTooltip('Cài đặt'));
      await _tapSettingsItem(tester, 'Tạo dữ liệu mẫu');
      expect(find.text('Đã tạo dữ liệu mẫu'), findsOneWidget);

      // Nút quay lại trên AppBar, nhãn của nó cũng phải là tiếng Việt.
      await _tap(tester, find.byTooltip('Quay lại'));

      expect(find.bySemanticsLabel('Chuỗi 5 ngày học liên tiếp'), findsOneWidget);
      expect(find.text('Đạt điểm A môn Tư Duy Tính Toán'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsOneWidget);
    });

    testWidgets('Xoá toàn bộ dữ liệu: Huỷ thì giữ, xác nhận thì về onboarding như mới cài', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await _pumpApp(tester);
      await _tap(tester, find.byTooltip('Cài đặt'));

      await _tapSettingsItem(tester, 'Xoá toàn bộ dữ liệu');
      expect(find.text('Xoá toàn bộ dữ liệu?'), findsOneWidget);
      await _tap(tester, find.text('Huỷ'));
      expect(GoalRepository().getAll(), hasLength(1));

      await _tapSettingsItem(tester, 'Xoá toàn bộ dữ liệu');
      await _tap(tester, find.text('Xoá hết'));

      expect(find.text('Tiếp tục'), findsOneWidget);
      expect(GoalRepository().getAll(), isEmpty);
      expect(ProfileRepository().isOnboardingDone, isFalse);
    });
  });

  group('Khung app', () {
    testWidgets('Đi hết vòng chính: Bắt đầu → động lực → phiên 5 phút → Tổng kết → Hôm nay', (
      tester,
    ) async {
      await _seedGoalAndHabit();
      await _pumpApp(tester);

      await holdToStart(tester);
      // Bước động lực toàn màn hình: không có thanh tab.
      expect(find.byType(NavigationBar), findsNothing);
      await reachReelsDone(tester);
      expect(find.text('Để sau'), findsOneWidget);

      await tester.tap(find.text('Bắt đầu 5 phút'));
      await tester.pumpAndSettle();
      expect(find.text('Kết thúc sớm'), findsOneWidget);
      expect(find.text('Ôn bài'), findsOneWidget);
      expect(find.text('05:00'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await _tap(tester, find.text('Kết thúc sớm'));
      await _tap(tester, find.text('Kết thúc'));
      expect(find.text('Tổng kết'), findsOneWidget);

      await _tap(tester, find.text('Về Hôm nay'));
      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('Thanh dưới có đúng 3 tab theo thứ tự và tab nào cũng mở được', (tester) async {
      await _seedGoalAndHabit();
      await _pumpApp(tester);

      final labels = tester
          .widgetList<NavigationDestination>(find.byType(NavigationDestination))
          .map((destination) => destination.label)
          .toList();
      expect(labels, ['Hôm nay', 'Thói quen', 'Tiến độ']);
      expect(find.text('Reels'), findsNothing);
      expect(find.text('Focus'), findsNothing);

      await _tap(tester, find.widgetWithText(NavigationDestination, 'Thói quen'));
      expect(find.byTooltip('Tạo thói quen'), findsOneWidget);

      await _tap(tester, find.widgetWithText(NavigationDestination, 'Tiến độ'));
      expect(find.text('Tiến độ sẽ hiện ở đây sau phiên học đầu tiên.'), findsOneWidget);

      await _tap(tester, find.widgetWithText(NavigationDestination, 'Hôm nay'));
      expect(find.text('Bắt đầu'), findsOneWidget);
    });

    testWidgets('Màn hình lấy đúng theme sáng/tối theo hệ thống', (tester) async {
      await _seedGoalAndHabit();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpApp(tester);

      final context = tester.element(find.text('Bắt đầu'));
      expect(Theme.of(context).scaffoldBackgroundColor, AppColors.darkBackground);
      expect(Theme.of(context).colorScheme.surfaceContainer, AppColors.darkSurface);
    });

    testWidgets('Tên rất dài trên màn hình nhỏ không gây tràn giao diện', (tester) async {
      await _completeOnboarding();
      await GoalRepository().save(
        Goal(id: 'g1', title: 'Mục tiêu ' * 8, reason: 'Lý do ' * 30, identity: 'học ' * 20),
      );
      await HabitRepository().save(
        Habit(id: 'h1', goalId: 'g1', name: 'Thói quen ' * 6, minMinutesPerDay: 1440),
      );
      await _pumpApp(tester);
      expect(tester.takeException(), isNull);

      await _tap(tester, find.widgetWithText(NavigationDestination, 'Thói quen'));
      expect(find.byTooltip('Tạo thói quen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Thẻ đã cất với tên rất dài không gây tràn giao diện', (tester) async {
      await _completeOnboarding();
      final habit = Habit(id: 'h1', goalId: 'g1', name: 'Thói quen ' * 6, minMinutesPerDay: 1440);
      await HabitRepository().save(habit);
      await pumpHabitCard(tester, habit);

      await _tap(tester, _ring);
      expect(tester.takeException(), isNull);
    });
  });
}
