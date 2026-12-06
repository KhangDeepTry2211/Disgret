// Tiện ích dùng chung cho các file test.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/providers/diji_providers.dart';
import 'package:focus_app/services/diji_notifier.dart';
import 'package:focus_app/app.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/reminder_plan.dart';
import 'package:focus_app/data/study_check_plan.dart';
import 'package:focus_app/data/repositories/reel_repository.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/providers/launch_providers.dart';
import 'package:focus_app/providers/reminder_providers.dart';
import 'package:focus_app/providers/tour_providers.dart';
import 'package:focus_app/services/native_bridge.dart';
import 'package:focus_app/services/plan_reminders.dart';
import 'package:focus_app/services/reminder_service.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/habit_card.dart';
import 'package:focus_app/widgets/hold_to_start_button.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Điện thoại nhỏ, để phát hiện lỗi tràn giao diện.
const Size smallPhone = Size(360, 640);

/// Mở các box Hive trong bộ nhớ: mỗi test bắt đầu như một lần cài app mới.
Future<void> openMemoryBoxes() async {
  for (final name in HiveBoxes.all) {
    await Hive.openBox<dynamic>(name, bytes: Uint8List(0));
  }
}

/// Dữ liệu thật trong reels.json, đọc trực tiếp từ file nên dùng được trong widget test.
final List<Reel> testReels = ReelRepository.parse(
  File(ReelRepository.assetPath).readAsStringSync(),
);

/// [clock] là đồng hồ giả: dùng khi test cần thời gian trôi qua, vì trong widget test
/// DateTime.now() không chạy theo tester.pump().
/// 5.3 The sea, Gret and other idle animations loop forever, which `pumpAndSettle` cannot wait
/// for. Tests run with the system "remove animations" setting on, so every looping widget shows
/// its end state (spec 003 FR-015). Tests of the animations themselves turn it off again.
void stillAnimations(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> pumpApp(
  WidgetTester tester, {
  Size size = smallPhone,
  DateTime Function()? clock,
  void Function(bool enabled)? onScreenAwakeChanged,
  FakeNativeBridge? native,
  List<Reel>? reels,
  FakeReminderService? reminders,
  FakeDijiNotifications? diji,
  bool launchScreen = false,
  bool guidedTour = false,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  stillAnimations(tester);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reelsProvider.overrideWith((ref) => reels ?? testReels),
        // Plugin giữ màn hình sáng không chạy trong môi trường test.
        screenAwakeProvider.overrideWithValue(
          (enabled) async => onScreenAwakeChanged?.call(enabled),
        ),
        nativeBridgeProvider.overrideWithValue(native ?? FakeNativeBridge()),
        // Local notifications are a platform plugin; tests record the plan instead.
        reminderServiceProvider.overrideWithValue(reminders ?? FakeReminderService()),
        dijiNotificationsProvider.overrideWithValue(diji ?? FakeDijiNotifications()),
        // The launch screen (spec 011) covers the app for 1.4 s; only its own tests turn it on.
        launchScreenProvider.overrideWithValue(launchScreen),
        // The guided tour (spec 022) covers Hôm nay; only its own tests turn it on.
        guidedTourEnabledProvider.overrideWithValue(guidedTour),
        if (clock != null) clockProvider.overrideWithValue(clock),
        ...overrides,
      ],
      child: const DisGretApp(),
    ),
  );
  // Wait for any font still loading before acting, so text does not change size mid-frame.
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
}

/// Pumps one widget alone (with providers, theme and Vietnamese locale), for parked widgets that
/// no screen shows any more (ADR-0004). Hive boxes must already be open.
Future<void> pumpStandalone(
  WidgetTester tester,
  Widget child, {
  Size size = smallPhone,
  DateTime Function()? clock,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  stillAnimations(tester);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [if (clock != null) clockProvider.overrideWithValue(clock)],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: child,
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
}

/// The parked Home habit card (ADR-0004), pumped alone.
Future<void> pumpHabitCard(
  WidgetTester tester,
  Habit habit, {
  Size size = smallPhone,
  DateTime Function()? clock,
}) => pumpStandalone(
  tester,
  Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.sm),
      children: [HabitCard(habit: habit)],
    ),
  ),
  size: size,
  clock: clock,
);

/// Spec 027 D6: the hold control sits in the blue card, below the fold on small phones; scroll it
/// to the middle of the screen (clear of the floating tab bar) like a student would.
Future<void> showStartControl(WidgetTester tester) async {
  await Scrollable.ensureVisible(tester.element(find.byType(HoldToStartButton)), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// Holds Hôm nay's start bar for the full hold (spec 018), the way a student starts studying.
/// With [settle] false it only pumps one frame after letting go.
Future<void> holdToStart(WidgetTester tester, {bool settle = true}) async {
  await showStartControl(tester);
  final gesture = await tester.startGesture(tester.getCenter(find.byType(HoldToStartButton)));
  // One frame starts the charge, then hold for the full time.
  await tester.pump();
  await tester.pump(AppMotion.holdToStart + const Duration(milliseconds: 50));
  await gesture.up();
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Giả lập người dùng thoát khỏi app: đi đúng trình tự trạng thái như trên máy thật.
void hideApp(WidgetTester tester) {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
}

/// Giả lập người dùng quay lại app.
void showApp(WidgetTester tester) {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

/// Plays every playing reel to its end, so the motivation step shows its end card (spec 002).
/// Needs a [FakeVideoPlayerPlatform] as `VideoPlayerPlatform.instance`.
Future<void> finishReel(WidgetTester tester) async {
  final player = VideoPlayerPlatform.instance as FakeVideoPlayerPlatform;
  for (final asset in player.playingAssets) {
    player.complete(asset);
  }
  await tester.pumpAndSettle();
}

/// Drags the reel down until the dose is used up and the closing screen shows (spec 028).
Future<void> reachReelsDone(WidgetTester tester) async {
  final stage = find.byKey(const ValueKey('reel-stage'));
  while (stage.evaluate().isNotEmpty) {
    await tester.drag(stage, const Offset(0, 300));
    await tester.pumpAndSettle();
  }
}

/// System Back.
Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Cuộn tới rồi bấm, vì nội dung có thể nằm ngoài màn hình nhỏ.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 1.1 Quiz (spec 015): "Không chắc" (or the question's own skip text) stores no answer.
Future<void> skipQuizQuestion(WidgetTester tester) =>
    tapAndSettle(tester, find.byKey(const ValueKey('quiz-unsure')));

/// Answers the 7 core questions of onboarding: reasons career then prove yourself, the
/// "journey" format (multi choice + Tiếp), a calm tone, and skips the last three.
Future<void> answerCoreQuiz(WidgetTester tester) async {
  await tapAndSettle(tester, find.text('Có công việc mình thật sự muốn làm'));
  await tapAndSettle(tester, find.text('Trở thành người mà trước đây ít ai tin'));
  await tapAndSettle(tester, find.text('Hành trình từ con số 0 đến thành công'));
  await tapAndSettle(tester, find.byKey(const ValueKey('quiz-next')));
  await tapAndSettle(tester, find.text('Nhẹ nhàng, ấm áp, không áp lực'));
  for (var i = 0; i < 3; i++) {
    await skipQuizQuestion(tester);
  }
}

/// Answers all 11 questions of "Làm lại quiz động lực": career and prove yourself, the rest skipped.
Future<void> answerFullQuiz(WidgetTester tester) async {
  await tapAndSettle(tester, find.text('Có công việc mình thật sự muốn làm'));
  await tapAndSettle(tester, find.text('Trở thành người mà trước đây ít ai tin'));
  for (var i = 0; i < 9; i++) {
    await skipQuizQuestion(tester);
  }
}

/// 2.2 Nhắc giờ học (spec 009): records every plan applied and every permission request.
class FakeReminderService implements ReminderService {
  final List<List<PlannedReminder>> plans = [];
  int permissionRequests = 0;

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async => plans.add(reminders);

  @override
  Future<void> requestPermission() async => permissionRequests++;

  void Function()? _onTap;

  @override
  void listenForTaps(void Function() onTap) => _onTap = onTap;

  /// Simulates the student tapping a reminder.
  void tap() => _onTap?.call();
}

/// Records what Diji would put in the notification shade (spec 032).
class FakeDijiNotifications implements DijiNotifications {
  FakeDijiNotifications({this.isSupported = true});

  @override
  final bool isSupported;

  final Map<int, DijiNotice> scheduled = {};
  final List<DijiNotice> shown = [];
  int cancels = 0;

  @override
  Future<void> schedule(int id, DijiNotice notice, DateTime at) async => scheduled[id] = notice;

  @override
  Future<void> show(int id, DijiNotice notice) async => shown.add(notice);

  @override
  Future<void> cancelAll() async {
    cancels++;
    scheduled.clear();
  }

  void Function(DijiAction? action)? _onTap;

  @override
  void listenForTaps(void Function(DijiAction? action) onTap) => _onTap = onTap;

  /// Simulates the student tapping a Diji notification or button.
  void tap(DijiAction? action) => _onTap?.call(action);

  /// The reminders before a date, as last planned.
  List<PlanReminder> plan = const [];
  void Function()? _onPlanTap;

  @override
  Future<void> replacePlan(List<PlanReminder> plan) async => this.plan = plan;

  @override
  void listenForPlanTaps(void Function() onTap) => _onPlanTap = onTap;

  void tapPlan() => _onPlanTap?.call();

  /// Part B (spec 037): what was last planned, and the ids still "in the shade".
  List<DijiPlannedNotice> daily = const [];
  Set<int> active = const {};
  int dailyCancels = 0;
  void Function(DijiAction? action)? _onDailyTap;

  @override
  Future<void> cancelDaily() async {
    dailyCancels++;
    daily = const [];
  }

  @override
  Future<void> replaceDaily(List<DijiPlannedNotice> items) async => daily = items;

  @override
  Future<Set<int>> activeIds() async => active;

  @override
  void listenForDailyTaps(void Function(DijiAction? action) onTap) => _onDailyTap = onTap;

  void tapDaily(DijiAction? action) => _onDailyTap?.call(action);
}

/// Phần Kotlin giả: mặc định đủ quyền, ghi lại các lệnh Flutter gửi xuống.
class FakeNativeBridge extends NativeBridge {
  FakeNativeBridge({
    this.usageAccess = true,
    this.overlay = true,
    this.notification = true,
    this.supported = true,
    this.apps = const [],
    this.screen = const ScreenStatus(),
  });

  /// 3.5 What `screenState` answers.
  ScreenStatus screen;

  bool usageAccess;
  bool overlay;
  bool notification;
  final bool supported;
  final List<InstalledApp> apps;

  /// Danh sách chặn của từng lần startGuard.
  final List<List<String>> guardStarts = [];
  int guardStops = 0;

  /// Các lệnh mở màn hình của hệ thống, theo thứ tự.
  final List<String> opened = [];

  /// Đặt khác null để giữ lại kết quả kiểm tra quyền, giả lập native trả lời chậm.
  Completer<void>? permissionsGate;

  /// Theo dõi đang bật theo các lệnh đã gửi.
  bool isGuarding = false;

  /// Hệ số thời gian của lần startGuard gần nhất.
  int lastTimeScale = 1;

  /// Số phút của từng lần startBreak.
  final List<int> breakStarts = [];
  int breakEnds = 0;

  /// Sự kiện đang nằm trong hàng đợi phía Kotlin.
  final List<Map<String, dynamic>> queuedEvents = [];

  void Function(NativeAction action)? _onAction;

  /// Giả lập phần Kotlin gửi một hành động sang Flutter.
  void emit(String action, {int? minutes, String? habitId}) =>
      _onAction!(NativeAction(action, minutes: minutes, habitId: habitId));

  /// 2.2 Each scheduleStudyChecks call (spec 023): the checks and the blocked list.
  final List<(List<StudyCheck>, Set<String>)> studyChecks = [];

  @override
  Future<void> scheduleStudyChecks(List<StudyCheck> checks, Set<String> blockedPackages) async =>
      studyChecks.add((checks, blockedPackages));

  @override
  void listenForActions(void Function(NativeAction action) onAction) {
    if (supported) _onAction = onAction;
  }

  @override
  bool get isSupported => supported;

  @override
  Future<ScreenStatus> screenState() async => screen;

  @override
  Future<bool> hasUsageAccess() async => usageAccess;

  @override
  Future<bool> hasOverlayPermission() async => overlay;

  @override
  Future<bool> hasNotificationPermission() async => notification;

  @override
  Future<GuardPermissions> checkPermissions() async {
    await permissionsGate?.future;
    return super.checkPermissions();
  }

  @override
  Future<void> openUsageAccessSettings() async => opened.add('usage');

  @override
  Future<void> openOverlaySettings() async => opened.add('overlay');

  @override
  Future<void> requestNotificationPermission() async => opened.add('notification');

  @override
  Future<List<InstalledApp>> getLaunchableApps() async => apps;

  @override
  Future<bool> startGuard(List<String> blockedPackages, {int timeScale = 1}) async {
    guardStarts.add(blockedPackages);
    lastTimeScale = timeScale;
    isGuarding = true;
    return true;
  }

  @override
  Future<bool> startBreak(int minutes) async {
    breakStarts.add(minutes);
    return isGuarding;
  }

  @override
  Future<void> endBreak() async => breakEnds++;

  @override
  Future<List<Map<String, dynamic>>> drainEvents() async {
    final events = [...queuedEvents];
    queuedEvents.clear();
    return events;
  }

  @override
  Future<void> stopGuard() async {
    guardStops++;
    isGuarding = false;
  }

  @override
  Future<void> showIntervention(String appName) async => opened.add('intervention:$appName');
}

/// Trình phát video giả: không phát gì thật, chỉ ghi lại video nào đang sống, đang phát,
/// và cho test tự đặt vị trí phát để giả lập thời gian trôi qua.
class FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  FakeVideoPlayerPlatform({
    this.videoDuration = const Duration(seconds: 15),
    this.videoSize = const Size(1080, 1920),
  });

  final Duration videoDuration;
  final Size videoSize;

  /// Video trong danh sách này sẽ báo lỗi khi khởi tạo.
  final Set<String> failingAssets = {};

  /// Toàn bộ video đã từng được tạo, theo thứ tự.
  final List<String> createdAssets = [];

  final Map<int, String> _assets = {};
  final Map<int, StreamController<VideoEvent>> _events = {};
  final Set<int> _playing = {};
  final Set<int> _looping = {};
  final Map<int, Duration> _positions = {};
  int _nextId = 1;

  /// Video đang được giữ trong bộ nhớ.
  List<String> get liveAssets => _assets.values.toList();

  /// Video đang phát.
  List<String> get playingAssets => [for (final id in _playing) _assets[id]!];

  bool isLooping(String asset) => _looping.contains(_idOf(asset));

  void setPosition(String asset, Duration position) => _positions[_idOf(asset)] = position;

  /// The video plays to its end, as the platform reports it (no loop).
  void complete(String asset) {
    final id = _idOf(asset);
    _playing.remove(id);
    _positions[id] = videoDuration;
    _events[id]!.add(VideoEvent(eventType: VideoEventType.completed));
  }

  int _idOf(String asset) => _assets.entries.firstWhere((entry) => entry.value == asset).key;

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = _nextId++;
    final asset = options.dataSource.asset ?? options.dataSource.uri!;
    createdAssets.add(asset);
    _assets[id] = asset;
    _positions[id] = Duration.zero;
    _events[id] = StreamController<VideoEvent>(
      // Bắt buộc có: thiếu onCancel thì lệnh cancel() của stream trả về một future nằm ngoài
      // đồng hồ giả của widget test, khiến controller.dispose() bị kẹt và không tới được dispose.
      onCancel: () async {},
      onListen: () {
        if (failingAssets.contains(asset)) {
          _events[id]!.addError(PlatformException(code: 'lỗi', message: 'Không mở được video'));
        } else {
          _events[id]!.add(
            VideoEvent(
              eventType: VideoEventType.initialized,
              duration: videoDuration,
              size: videoSize,
            ),
          );
        }
      },
    );
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async {
    _assets.remove(playerId);
    _playing.remove(playerId);
    _looping.remove(playerId);
    await _events.remove(playerId)?.close();
  }

  @override
  Future<void> play(int playerId) async => _playing.add(playerId);

  @override
  Future<void> pause(int playerId) async => _playing.remove(playerId);

  @override
  Future<void> setLooping(int playerId, bool looping) async {
    looping ? _looping.add(playerId) : _looping.remove(playerId);
  }

  @override
  Future<Duration> getPosition(int playerId) async => _positions[playerId] ?? Duration.zero;

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async => _positions[playerId] = position;

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(int playerId, bool prevent) async {}

  @override
  Widget buildView(int playerId) => const SizedBox.expand();
}
