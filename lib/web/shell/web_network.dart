// 5.4 Whether the browser says it has a network (spec 038 T151). Studying, plans and statistics
// work without one; friends, groups and sync do not, and the shell says so on every screen.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'web_network_stub.dart' if (dart.library.js_interop) 'web_network_web.dart';

abstract class WebNetwork {
  bool get online;

  /// [onChange] is called when the browser gains or loses its network.
  void watch(void Function(bool online) onChange);

  void dispose();
}

final webNetworkProvider = Provider<WebNetwork>((ref) {
  final network = createWebNetwork();
  ref.onDispose(network.dispose);
  return network;
});

class WebOnlineNotifier extends Notifier<bool> {
  @override
  bool build() {
    final network = ref.watch(webNetworkProvider);
    network.watch((online) => state = online);
    return network.online;
  }
}

final webOnlineProvider = NotifierProvider<WebOnlineNotifier, bool>(WebOnlineNotifier.new);
