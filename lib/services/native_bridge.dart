// 7.1, 2.1, 7.2, 2.3, 2.4, 8.2 Cầu nối sang phần Kotlin qua MethodChannel "focus/native".
// Trên web và iOS không gọi native và trả về giá trị mặc định.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/study_check_plan.dart';

/// 2.1 Một app cài trên máy.
class InstalledApp {
  const InstalledApp({required this.packageName, required this.name, required this.icon});

  /// What Kotlin sends for getLaunchableApps (native-bridge.md): a list of maps
  /// {packageName, name, icon (PNG bytes)}. Entries without a package are skipped.
  static List<InstalledApp> listFrom(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final app in raw)
        if (app is Map && app['packageName'] is String)
          InstalledApp(
            packageName: app['packageName'] as String,
            name: app['name'] is String ? app['name'] as String : app['packageName'] as String,
            icon: app['icon'] is Uint8List ? app['icon'] as Uint8List : Uint8List(0),
          ),
    ];
  }

  final String packageName;
  final String name;
  final Uint8List icon;
}

class NativeAction {
  const NativeAction(this.name, {this.minutes, this.habitId});

  static const String interventionShown = 'intervention_shown';
  static const String resumeFocus = 'resume_focus';
  static const String openReelsDistracted = 'open_reels_distracted';
  static const String breakStarted = 'break_started';
  static const String breakEnded = 'break_ended';

  /// 2.2 "Bắt đầu học ngay" on the scheduled interruption (spec 023); carries [habitId].
  static const String startScheduled = 'start_scheduled';

  /// 3.5 The screen turned off (spec 037): a locked screen is not a distraction.
  static const String screenOff = 'screen_off';

  final String name;
  final int? minutes;
  final String? habitId;
}

class GuardPermissions {
  const GuardPermissions({
    required this.usageAccess,
    required this.overlay,
    required this.notification,
  });

  final bool usageAccess;
  final bool overlay;
  final bool notification;

  bool get canGuard => usageAccess && overlay;
}

/// 3.5 Whether the screen is on and unlocked (spec 037, `screenState`).
class ScreenStatus {
  const ScreenStatus({this.interactive = true, this.locked = false});

  final bool interactive;
  final bool locked;

  /// Screen on and not locked: the only state in which leaving the app is a distraction.
  bool get inUse => interactive && !locked;
}

class NativeBridge {
  const NativeBridge();

  static const MethodChannel _channel = MethodChannel('focus/native');

  /// Chỉ hỗ trợ Android native. Trên iOS và Web sẽ tắt.
  bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    if (!isSupported) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      debugPrint('Lỗi native khi gọi $method: $error');
    } on MissingPluginException catch (error) {
      debugPrint('Không tìm thấy hàm native $method: $error');
    }
    return null;
  }

  Future<bool> _ask(String method) async => await _invoke<bool>(method) ?? false;

  // ---------- Hành động từ Kotlin sang Flutter ----------

  void listenForActions(void Function(NativeAction action) onAction) {
    if (!isSupported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'onNativeAction') return;
      final arguments = call.arguments as Map<Object?, Object?>;
      onAction(
        NativeAction(
          arguments['action']! as String,
          minutes: arguments['minutes'] as int?,
          habitId: arguments['habitId'] as String?,
        ),
      );
    });
    _invoke<void>('nativeReady');
  }

  /// 3.5 Screen state; where unknown (web, iOS, an error) the screen counts as in use.
  Future<ScreenStatus> screenState() async {
    final map = await _invoke<Map<Object?, Object?>>('screenState');
    if (map == null) return const ScreenStatus();
    return ScreenStatus(
      interactive: map['interactive'] as bool? ?? true,
      locked: map['locked'] as bool? ?? false,
    );
  }

  // ---------- 7.1 Quyền truy cập ----------

  Future<bool> hasUsageAccess() => _ask('hasUsageAccess');
  Future<void> openUsageAccessSettings() => _invoke<void>('openUsageAccessSettings');
  Future<bool> hasOverlayPermission() => _ask('hasOverlayPermission');
  Future<void> openOverlaySettings() => _invoke<void>('openOverlaySettings');
  Future<bool> hasNotificationPermission() => _ask('hasNotificationPermission');
  Future<void> requestNotificationPermission() => _invoke<void>('requestNotificationPermission');

  Future<GuardPermissions> checkPermissions() async => GuardPermissions(
    usageAccess: await hasUsageAccess(),
    overlay: await hasOverlayPermission(),
    notification: await hasNotificationPermission(),
  );

  // ---------- 2.1 Danh sách app ----------

  Future<List<InstalledApp>> getLaunchableApps() async {
    // Kotlin answers with a list, not a JSON string (fixed after "Ứng dụng cần nhắc" could not
    // read the list since commit bfab4e3).
    return InstalledApp.listFrom(await _invoke<Object?>('getLaunchableApps'));
  }

  // ---------- 7.2 Theo dõi app đang mở ----------

  Future<bool> startGuard(List<String> blockedPackages, {int timeScale = 1}) async =>
      await _invoke<bool>('startGuard', {
        'blockedPackages': blockedPackages,
        'timeScale': timeScale,
      }) ??
      false;

  Future<void> stopGuard() => _invoke<void>('stopGuard');

  // ---------- 2.4 Nghỉ có chủ đích ----------

  Future<bool> startBreak(int minutes) async =>
      await _invoke<bool>('startBreak', {'minutes': minutes}) ?? false;

  Future<void> endBreak() => _invoke<void>('endBreak');

  // ---------- 2.3 Màn can thiệp ----------

  Future<void> showIntervention(String appName) =>
      _invoke<void>('showIntervention', {'appName': appName});

  // ---------- 2.2 Nhắc giờ học có chặn app (spec 023) ----------

  /// Replaces every scheduled check. At each check's time, Android covers a blocked app that is on
  /// screen; without Usage access or "display over other apps" nothing happens (the notification
  /// of spec 009 still comes).
  Future<void> scheduleStudyChecks(List<StudyCheck> checks, Set<String> blockedPackages) =>
      _invoke<void>('scheduleStudyChecks', {
        'checks': [for (final check in checks) check.toMap()],
        'blocked': blockedPackages.toList(),
      });

  // ---------- 8.2 Hàng đợi sự kiện ----------

  Future<List<Map<String, dynamic>>> drainEvents() async {
    final events = await _invoke<String>('drainEvents');
    if (events == null) return const [];
    return (jsonDecode(events) as List<dynamic>).cast<Map<String, dynamic>>();
  }
}
