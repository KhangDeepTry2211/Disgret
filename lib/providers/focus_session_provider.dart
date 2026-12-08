// 3.1 Thiết lập phiên + 3.2 Phát hiện lơ là – trạng thái của phiên học.
// Notifier sống ở cấp ứng dụng nên phiên vẫn chạy khi chuyển tab. Phần tính toán nằm trong
// FocusSessionTimer; ở đây chỉ nối nó với giao diện, Hive, bộ đếm và màn hình sáng.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/habit_progress.dart';
import '../data/models/habit.dart';
import '../data/models/session.dart';
import '../data/repositories/focus_session_store.dart';
import '../data/repositories/hive_repository.dart';
import '../services/focus_session_timer.dart';
import '../services/native_bridge.dart';
import '../services/today_focus.dart';
import '../web/data/web_away_log.dart';
import '../web/web_config.dart';
import 'app_providers.dart';
import 'sea_cafe_providers.dart';

/// chưa bắt đầu → đang chạy → kết thúc.
enum FocusPhase { setup, running, finished }

/// 3.3 Tín hiệu "người dùng vừa quay lại sau một lần xao nhãng" để giao diện phản hồi.
class FocusNudge {
  const FocusNudge({required this.distractionIndex, required this.away, this.since});

  final int distractionIndex;
  final Duration away;

  /// When the student left.
  final DateTime? since;
}

/// Ảnh chụp trạng thái phiên tại một thời điểm, để giao diện hiển thị.
class FocusSessionState {
  const FocusSessionState({
    this.phase = FocusPhase.setup,
    this.habit,
    this.plannedMinutes = 0,
    this.remaining = Duration.zero,
    this.progress = 0,
    this.focused = Duration.zero,
    this.totalAway = Duration.zero,
    this.distractionCount = 0,
    this.isPaused = false,
    this.finishedOnTime = false,
    this.nudge,
    this.breakRemaining,
    this.interventionCount = 0,
    this.breakCount = 0,
    this.autoSaved = false,
    this.saved = false,
    this.rating,
    this.note = '',
  });

  final FocusPhase phase;
  final Habit? habit;
  final int plannedMinutes;
  final Duration remaining;

  /// Tỉ lệ thời gian đã trôi qua, từ 0 đến 1.
  final double progress;
  final Duration focused;
  final Duration totalAway;
  final int distractionCount;
  final bool isPaused;

  /// True nếu phiên chạy tới hết giờ, false nếu kết thúc sớm.
  final bool finishedOnTime;

  /// Chỉ có giá trị đúng ở lần cập nhật ngay sau khi người dùng quay lại.
  final FocusNudge? nudge;

  /// 2.4 Thời gian nghỉ còn lại; null nghĩa là không đang nghỉ.
  final Duration? breakRemaining;

  /// 2.3 Số lần Reset break đã chặn trong phiên.
  final int interventionCount;

  /// 2.4 Số lần nghỉ có chủ đích trong phiên.
  final int breakCount;

  /// Spec 038: the session ended while the tab was closed and has already been saved.
  final bool autoSaved;

  /// The finished session is stored with the student's answer, so it is not asked for again.
  final bool saved;

  /// The feeling (1–5) and the note chosen after the session. Kept with the session, not with a
  /// page, so leaving the page does not lose them.
  final int? rating;
  final String note;

  bool get isRunning => phase == FocusPhase.running;
}

/// Kết quả khi lưu phiên, để màn Tổng kết biết có hiện thông báo streak không.
class FocusSaveResult {
  const FocusSaveResult({required this.habitCompleted, required this.streakGained});

  /// Phiên này làm thói quen hôm nay chuyển từ chưa xong sang hoàn thành.
  final bool habitCompleted;

  /// Phiên này làm streak chung tăng thêm.
  final bool streakGained;
}

/// Giữ màn hình sáng. Tách thành provider để test thay được, vì plugin không chạy trong test.
final screenAwakeProvider = Provider<Future<void> Function(bool enabled)>((ref) {
  return (enabled) async {
    if (kIsWeb) return; // Bản web chỉ để xem nhanh giao diện nên không cần giữ màn hình sáng.
    try {
      await WakelockPlus.toggle(enable: enabled);
    } on Exception catch (error) {
      // Không giữ được màn hình sáng thì phiên học vẫn phải chạy bình thường.
      debugPrint('Không đổi được trạng thái giữ màn hình sáng: $error');
    }
  };
});

/// Keeps the running session across a reload (spec 038). Null on the phone, whose process keeps the
/// session in memory; tests of the web override it.
final focusSessionStoreProvider = Provider<FocusSessionStore?>(
  (ref) => kIsWeb ? FocusSessionStore() : null,
);

/// The web's local away log (spec 038 FR-023). Null on the phone; tests of the web override it.
final awayLogProvider = Provider<WebAwayLog?>(
  (ref) => kIsWeb ? WebAwayLog(ref.read(eventRepositoryProvider)) : null,
);

class FocusSessionNotifier extends Notifier<FocusSessionState> {
  /// Đếm 4 lần mỗi giây để số giây hiển thị không bị nhảy cóc. Mỗi lần chỉ đọc lại đồng hồ,
  /// không cộng dồn gì nên bộ đếm chạy lệch hay bị dừng trong nền cũng không làm sai số liệu.
  static const Duration _tickInterval = Duration(milliseconds: 250);

  /// How often a running session notes that the page is still alive.
  static const Duration heartbeat = Duration(seconds: 5);

  FocusSessionStore? _store;
  DateTime? _lastBeat;

  FocusSessionTimer? _timer;
  Timer? _ticker;
  String? _sessionId;

  /// 5.3 Id of the current (running or finished, not yet reset) session, so the sea clarity can
  /// tell whether it is already saved (feature 003, research R1 and R7).
  String? get sessionId => _sessionId;

  /// Đồng hồ đang dừng vì người dùng ở màn Reels, không phải do chọn nghỉ.
  bool _pausedForReels = false;

  /// 2.4 Mốc hết giờ nghỉ; null nghĩa là không đang nghỉ.
  DateTime? _breakEndsAt;

  int _interventionCount = 0;
  int _breakCount = 0;

  /// App đang bị ẩn, tức người dùng đang ở app khác.
  bool _isAppHidden = false;

  /// Web (spec 038): when the window lost the focus while the tab stayed visible. It becomes an
  /// absence only once it lasts longer than the grace period.
  DateTime? _blurredSince;

  /// Trong lần rời app này người dùng đã được nhắc rồi (màn chặn, hoặc thông báo hết giờ nghỉ),
  /// nên lúc quay lại không nhắc thêm lần nữa.
  bool _remindedWhileAway = false;

  /// Lấy sẵn ở build vì Riverpod không cho dùng ref trong onDispose,
  /// mà lúc huỷ phiên vẫn phải tắt được chế độ giữ màn hình sáng.
  late Future<void> Function(bool enabled) _setScreenAwake;

  /// 7.2 Cũng lấy sẵn vì lý do trên: lúc huỷ phiên vẫn phải tắt được việc theo dõi app.
  late NativeBridge _native;

  @override
  FocusSessionState build() {
    _setScreenAwake = ref.read(screenAwakeProvider);
    _native = ref.read(nativeBridgeProvider);
    _store = ref.read(focusSessionStoreProvider);
    // Đổi danh sách app cần nhắc giữa phiên thì áp dụng ngay.
    ref.listen(blockedAppsProvider, (_, _) {
      if (state.isRunning) unawaited(_syncGuard());
    });
    ref.onDispose(_stopBackgroundWork);
    return const FocusSessionState();
  }

  /// Bắt đầu phiên mới. Đang có phiên thì không làm gì: không bao giờ tạo phiên chồng lên nhau.
  void start({required Habit habit, required int minutes}) {
    if (state.phase != FocusPhase.setup) return;

    final isDemo = ref.read(profileProvider)?.demoMode ?? false;
    _timer = FocusSessionTimer(
      planned: Duration(minutes: minutes),
      clock: ref.read(clockProvider),
      timeScale: isDemo ? FocusSessionTimer.demoTimeScale : 1,
    );
    _sessionId = newId();
    _clearSessionMarks();
    _ticker = Timer.periodic(_tickInterval, (_) => tick());
    _setScreenAwake(true);
    state = _snapshot(habit: habit, minutes: minutes, phase: FocusPhase.running);
    _persist();
    unawaited(_syncGuard());
  }

  // ---------- Resume after a reload (spec 038) ----------

  void _persist() {
    final store = _store;
    final timer = _timer;
    final habit = state.habit;
    if (store == null || timer == null || habit == null) return;
    final now = ref.read(clockProvider)();
    _lastBeat = now;
    unawaited(
      store.save({
        'sessionId': _sessionId,
        'habitId': habit.id,
        'plannedMinutes': state.plannedMinutes,
        'finished': state.phase == FocusPhase.finished,
        'finishedOnTime': state.finishedOnTime,
        'rating': state.rating,
        'note': state.note,
        'lastSeen': now.toIso8601String(),
        ...timer.toMap(),
      }),
    );
  }

  /// Reads back the session a closed or reloaded tab left behind. A running one continues with the
  /// time that is really left. One whose time ran out meanwhile (or that ended and was never saved)
  /// is finished and saved; the time the tab was gone counts as away, not as focus.
  Future<void> restore() async {
    final store = _store;
    if (store == null || state.phase != FocusPhase.setup) return;
    final map = store.read();
    if (map == null) return;
    final habit = ref.read(habitsProvider).where((h) => h.id == map['habitId']).firstOrNull;
    if (habit == null) {
      await store.clear();
      return;
    }
    final minutes = map['plannedMinutes'] as int;
    final timer = FocusSessionTimer.restore(
      map,
      planned: Duration(minutes: minutes),
      clock: ref.read(clockProvider),
    );
    _timer = timer;
    _sessionId = map['sessionId'] as String;
    _clearSessionMarks();

    if (map['finished'] == true) {
      state = _snapshot(
        habit: habit,
        minutes: minutes,
        phase: FocusPhase.finished,
        finishedOnTime: map['finishedOnTime'] == true,
        rating: map['rating'] is int ? map['rating'] as int : null,
        note: map['note'] is String ? map['note'] as String : '',
      );
    } else {
      timer.leaveAt(DateTime.parse(map['lastSeen'] as String));
      state = _snapshot(habit: habit, minutes: minutes, phase: FocusPhase.running);
      _ticker = Timer.periodic(_tickInterval, (_) => tick());
      _setScreenAwake(!timer.isPaused);
      onAppResumed();
    }
    if (state.phase == FocusPhase.finished) {
      await save();
      // Stored, but the student may still answer.
      state = _snapshot(autoSaved: true, saved: false);
    }
  }

  /// Bắt đầu với thói quen hôm nay, dùng khi mở Focus kèm số phút. Chưa có thói quen thì thôi,
  /// màn Focus sẽ hiện bước thiết lập.
  void startWithTodayHabit(int minutes) {
    final habit = ref.read(todayHabitProvider);
    if (habit != null) start(habit: habit, minutes: minutes);
  }

  /// Đọc lại đồng hồ và cập nhật giao diện; hết giờ thì kết thúc phiên.
  void tick() {
    final timer = _timer;
    if (timer == null || !state.isRunning) return;

    // Service thường báo hết giờ nghỉ trước. Mốc này để phòng khi không có service nào báo,
    // ví dụ học không cần Reset break mà vẫn chọn "Nghỉ 5 phút" trên sheet nhắc.
    final breakEndsAt = _breakEndsAt;
    if (breakEndsAt != null && !ref.read(clockProvider)().isBefore(breakEndsAt)) _endBreak(timer);

    _countLongBlur(timer);
    if (timer.isTimeUp) {
      _finish(onTime: true);
    } else {
      state = _snapshot();
      final last = _lastBeat;
      if (last == null || ref.read(clockProvider)().difference(last) >= heartbeat) _persist();
    }
  }

  // ---------- 3.2 Phát hiện lơ là ----------

  void onAppHidden() {
    _isAppHidden = true;
    if (!state.isRunning) return;
    // A window that lost the focus first was already left then.
    final since = _blurredSince;
    _blurredSince = null;
    if (since != null) _timer?.leaveAt(since);
    _timer?.leave();
    _persist();
  }

  /// The browser window lost the focus (another window or screen) while the tab stayed visible.
  void onWindowBlurred() {
    final timer = _timer;
    if (_isAppHidden || timer == null || !state.isRunning || timer.isPaused) return;
    _blurredSince ??= ref.read(clockProvider)();
  }

  /// The window has the focus again. A blur within the grace period never happened.
  void onWindowFocused() {
    final timer = _timer;
    if (_blurredSince == null || timer == null || !state.isRunning) {
      _blurredSince = null;
      return;
    }
    _countLongBlur(timer);
    _blurredSince = null;
    if (timer.isAway) onAppResumed();
  }

  void _countLongBlur(FocusSessionTimer timer) {
    final since = _blurredSince;
    if (since == null || timer.isAway) return;
    if (ref.read(clockProvider)().difference(since) <= WebConfig.awayGrace) return;
    timer.leaveAt(since);
    _persist();
  }

  void onAppResumed() {
    _isAppHidden = false;
    _blurredSince = null;
    final wasReminded = _remindedWhileAway;
    _remindedWhileAway = false;

    final timer = _timer;
    if (timer == null || !state.isRunning) return;

    final result = timer.comeBack();
    if (result != null) _logDistraction(result);

    if (timer.isTimeUp) {
      _finish(onTime: true);
    } else if (result != null && !wasReminded) {
      state = _snapshot(
        nudge: FocusNudge(
          distractionIndex: result.distractionIndex,
          away: result.away,
          since: result.since,
        ),
      );
    } else {
      state = _snapshot();
    }
    if (state.isRunning) _persist();
  }

  void _logDistraction(FocusReturn result) {
    ref
        .read(eventRepositoryProvider)
        .logSessionDistracted(
          awaySeconds: result.away.inSeconds,
          distractionIndex: result.distractionIndex,
        );
    final log = ref.read(awayLogProvider);
    final id = _sessionId;
    if (log != null && id != null) {
      unawaited(log.record(sessionId: id, leftAt: result.since, away: result.counted));
    }
  }

  // ---------- Tạm dừng ----------

  /// 3.3 Xem reel trong phiên: đồng hồ dừng, không tính xao nhãng cũng không tính tập trung.
  void setWatchingReels(bool isWatching) {
    // Called from a post-frame callback when the motivation screen closes; the app (and this
    // notifier) may already be disposed by then.
    if (!ref.mounted) return;
    final timer = _timer;
    if (timer == null || !state.isRunning) return;

    if (isWatching && !timer.isPaused) {
      _pausedForReels = true;
      _pause(timer);
    } else if (!isWatching && _pausedForReels) {
      _pausedForReels = false;
      _resume(timer);
    }
  }

  /// 3.3 Người dùng chọn nghỉ trên sheet nhắc trong app: báo service chuyển sang chế độ nghỉ.
  void takeBreak({required int minutes}) {
    if (_beginBreak(minutes)) unawaited(_native.startBreak(minutes));
  }

  /// 2.4 Người dùng bấm "Tiếp tục" trong lúc nghỉ: báo service về chế độ chặn.
  void resumeFromBreak() {
    final timer = _timer;
    if (timer == null || !state.isRunning || _breakEndsAt == null) return;
    _endBreak(timer);
    unawaited(_native.endBreak());
  }

  // ---------- 2.3, 2.4 Hành động từ màn can thiệp và service ----------

  /// 2.3 Màn chặn vừa hiện.
  void onInterventionShown() {
    if (_timer == null || !state.isRunning) return;
    _interventionCount++;
    _remindedWhileAway = true;
    state = _snapshot();
  }

  /// 2.4 Người dùng đã chọn nghỉ ngay trên màn chặn, service đã ở chế độ nghỉ rồi.
  void onBreakStarted(int minutes) => _beginBreak(minutes);

  /// 2.4 Service báo hết giờ nghỉ.
  void onBreakEnded() {
    final timer = _timer;
    if (timer != null && state.isRunning && _breakEndsAt != null) _endBreak(timer);
  }

  /// Dừng đồng hồ để nghỉ. Trả về false nếu không có gì để nghỉ, hoặc đang nghỉ rồi.
  bool _beginBreak(int minutes) {
    final timer = _timer;
    if (timer == null || !state.isRunning || _breakEndsAt != null) return false;

    // Đoạn đã ở ngoài trước lúc chọn nghỉ vẫn là 1 lần xao nhãng; thời gian nghỉ thì không.
    final closing = timer.comeBack();
    if (closing != null) _logDistraction(closing);

    _pausedForReels = false; // Đang xem reel mà chọn nghỉ thì từ giờ đây là giờ nghỉ.
    _breakEndsAt = ref.read(clockProvider)().add(Duration(minutes: minutes) ~/ timer.timeScale);
    _breakCount++;
    _pause(timer);
    return true;
  }

  void _endBreak(FocusSessionTimer timer) {
    _breakEndsAt = null;
    _resume(timer);
    // Hết giờ nghỉ mà chưa quay lại thì từ lúc này tính là đang rời app, như mọi lần rời app khác.
    // Người dùng đã được thông báo nhắc rồi nên lúc quay lại không nhắc thêm.
    if (_isAppHidden) {
      timer.leave();
      _remindedWhileAway = true;
    }
  }

  void _clearSessionMarks() {
    _pausedForReels = false;
    _breakEndsAt = null;
    _interventionCount = 0;
    _breakCount = 0;
    _remindedWhileAway = false;
    _blurredSince = null;
  }

  /// The web's "Tạm dừng" and "Tiếp tục" button (spec 038): pauses a running session, or resumes it.
  /// The phone pauses only for reels and breaks, so it never calls this.
  void togglePause() {
    final timer = _timer;
    if (timer == null || !state.isRunning) return;
    if (timer.isPaused) {
      _resume(timer);
    } else {
      _pause(timer);
    }
  }

  void _pause(FocusSessionTimer timer) {
    _blurredSince = null;
    timer.pause();
    _setScreenAwake(false);
    state = _snapshot();
    _persist();
  }

  void _resume(FocusSessionTimer timer) {
    timer.resume();
    _setScreenAwake(true);
    state = _snapshot();
    _persist();
  }

  // ---------- 7.2 Theo dõi app đang mở ----------

  /// Số thứ tự của lệnh mới nhất. Kiểm tra quyền mất một lúc, trong lúc đó phiên có thể đã kết thúc,
  /// đã chuyển sang nghỉ hoặc danh sách app đã đổi, nên lệnh nào không còn mới nhất thì tự bỏ.
  int _latestGuardRequest = 0;

  /// Bật theo dõi nếu đủ quyền và có app cần nhắc. Thiếu quyền thì phiên học vẫn chạy bình thường.
  Future<void> _syncGuard() async {
    final blocked = ref.read(blockedAppsProvider);
    if (blocked.isEmpty) {
      _stopGuard();
      return;
    }

    final request = ++_latestGuardRequest;
    final timeScale = _timer?.timeScale ?? 1;
    final permissions = await _native.checkPermissions();
    if (request == _latestGuardRequest && permissions.canGuard) {
      await _native.startGuard(blocked.toList(), timeScale: timeScale);
    }
  }

  void _stopGuard() {
    _latestGuardRequest++;
    unawaited(_native.stopGuard());
  }

  // ---------- Kết thúc ----------

  /// Kết thúc sớm: phiên vẫn được giữ với thời gian thực tế.
  void finishEarly() {
    if (state.isRunning) _finish(onTime: false);
  }

  void _finish({required bool onTime}) {
    final closing = _timer!.finish();
    if (closing != null) _logDistraction(closing);

    _breakEndsAt = null;
    _stopBackgroundWork();
    state = _snapshot(phase: FocusPhase.finished, finishedOnTime: onTime);
    _persist();
  }

  /// Tắt mọi thứ chỉ cần trong lúc học: bộ đếm, giữ màn hình sáng, theo dõi app.
  void _stopBackgroundWork() {
    _ticker?.cancel();
    _ticker = null;
    _setScreenAwake(false);
    _stopGuard();
  }

  /// Spec 038: what the student is choosing on the finished screen, noted before they press save.
  void setFeedback({int? rating, String? note}) {
    if (state.phase != FocusPhase.finished || state.saved) return;
    state = _snapshot(rating: rating, note: note);
    _persist();
  }

  /// 3.4 Lưu phiên rồi cập nhật thói quen và streak. Gọi lại nhiều lần cũng không bị tính trùng,
  /// vì id phiên không đổi.
  Future<FocusSaveResult> save({int? rating, String note = ''}) async {
    final timer = _timer!;
    final habit = state.habit!;
    final today = ref.read(todayProvider);
    final wasDone = HabitProgress.isDone(habit, today, ref.read(habitLogsProvider));
    final streakBefore = ref.read(overallStreakProvider);
    // Saving again never takes away a feeling or a note: an empty answer keeps the earlier one.
    final stored = ref.read(sessionRepositoryProvider).getById(_sessionId!);
    final feeling = rating ?? state.rating ?? stored?.selfRating;
    final words = [note, state.note, stored?.note ?? ''].map((text) => text.trim());
    final text = words.firstWhere((text) => text.isNotEmpty, orElse: () => '');

    final session = Session(
      id: _sessionId!,
      habitId: habit.id,
      start: timer.startedAt,
      end: timer.endedAt,
      plannedMinutes: state.plannedMinutes,
      focusedSeconds: state.focused.inSeconds,
      distractionCount: state.distractionCount,
      awaySeconds: state.totalAway.inSeconds,
      selfRating: feeling,
      note: text,
      place: ref.read(studyPlaceProvider),
    );
    await ref.read(sessionRepositoryProvider).save(session);
    await ref.read(habitLogsProvider.notifier).recordSession(session);
    await _store?.clear();
    // Not when the page has already moved on to another session meanwhile.
    if (ref.mounted && _sessionId == session.id) {
      state = _snapshot(rating: feeling, note: text, saved: true);
    }

    final isDone = HabitProgress.isDone(habit, today, ref.read(habitLogsProvider));
    return FocusSaveResult(
      habitCompleted: isDone && !wasDone,
      streakGained: ref.read(overallStreakProvider) > streakBefore,
    );
  }

  /// Về lại bước thiết lập, sẵn sàng cho phiên tiếp theo.
  void reset() {
    _stopBackgroundWork();
    _timer = null;
    _sessionId = null;
    _clearSessionMarks();
    unawaited(_store?.clear());
    state = const FocusSessionState();
  }

  FocusSessionState _snapshot({
    Habit? habit,
    int? minutes,
    FocusPhase? phase,
    bool? finishedOnTime,
    FocusNudge? nudge,
    bool? autoSaved,
    bool? saved,
    int? rating,
    String? note,
  }) {
    final timer = _timer!;
    final breakEndsAt = _breakEndsAt;
    return FocusSessionState(
      breakRemaining: breakEndsAt == null ? null : _breakTimeLeft(breakEndsAt, timer),
      interventionCount: _interventionCount,
      breakCount: _breakCount,
      phase: phase ?? state.phase,
      habit: habit ?? state.habit,
      plannedMinutes: minutes ?? state.plannedMinutes,
      remaining: timer.remaining,
      progress: timer.progress,
      focused: timer.focused,
      totalAway: timer.totalAway,
      distractionCount: timer.distractionCount,
      isPaused: timer.isPaused,
      finishedOnTime: finishedOnTime ?? state.finishedOnTime,
      nudge: nudge,
      autoSaved: autoSaved ?? state.autoSaved,
      saved: saved ?? state.saved,
      rating: rating ?? state.rating,
      note: note ?? state.note,
    );
  }

  /// Thời gian nghỉ còn lại, theo cùng thang thời gian với đồng hồ của phiên.
  Duration _breakTimeLeft(DateTime breakEndsAt, FocusSessionTimer timer) {
    final left = breakEndsAt.difference(ref.read(clockProvider)()) * timer.timeScale;
    return left.isNegative ? Duration.zero : left;
  }
}

final focusSessionProvider = NotifierProvider<FocusSessionNotifier, FocusSessionState>(
  FocusSessionNotifier.new,
);

/// 5.1 Hôm nay's "Tập trung" and "Xao nhãng" cards (spec 027 D7): read again whenever a session
/// starts or ends, a habit is logged or the day changes.
final todayFocusProvider = Provider<TodayFocus>((ref) {
  ref.watch(focusSessionProvider.select((state) => state.isRunning));
  ref.watch(habitLogsProvider);
  return TodayFocus.from(ref.read(sessionRepositoryProvider).getAll(), ref.watch(todayProvider));
});
