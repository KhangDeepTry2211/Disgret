// Outside a browser (tests): always online.
import 'web_network.dart';

class _AlwaysOnline implements WebNetwork {
  @override
  bool get online => true;

  @override
  void watch(void Function(bool online) onChange) {}

  @override
  void dispose() {}
}

WebNetwork createWebNetwork() => _AlwaysOnline();
