// 5.3 Màn chờ (spec 011): whether the Gret launch screen shows when DisGret opens, and when it may
// start moving.
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// On in the app; widget tests turn it off (`pumpApp`) so they start on the first screen.
final launchScreenProvider = Provider<bool>((ref) => true);

/// Completes once the first frame is really on screen, which is when the system splash goes. The
/// launch screen waits for it (at most `AppLaunch.shownWaitCap`): counting from the first frame
/// built instead, most of Gret's leap played behind the system splash (seen on the emulator,
/// 2026-12-06). Tests draw no real frames, so `pumpApp` hands it over at once.
final launchShownProvider = Provider<Future<void>>(
  (ref) => WidgetsBinding.instance.waitUntilFirstFrameRasterized,
);

/// Turns true when the launch screen starts diving into the app, so Hôm nay greets the student
/// where they can see it, not behind the launch screen. Stays false when there is no launch screen.
final launchDoneProvider = NotifierProvider<LaunchDone, bool>(LaunchDone.new);

class LaunchDone extends Notifier<bool> {
  @override
  bool build() => false;

  void finish() => state = true;
}
