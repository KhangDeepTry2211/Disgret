// 1.2 The reel library (spec 035, ADR-0020): which clips can be shown now, and the downloaded ones
// on the phone. The address of the host is a build setting; without it only the clips inside the
// app are offered.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models/reel.dart';
import '../services/reel_cache.dart';
import '../services/reel_store.dart';
import 'app_providers.dart';

/// `--dart-define=REELS_BASE_URL=https://<project>.web.app` (or the file with the other settings).
const String _baseUrl = String.fromEnvironment('REELS_BASE_URL');

/// Overridable in tests.
final reelsBaseUrlProvider = Provider<String>((ref) => _baseUrl);

/// The cloud is used only over HTTPS (ADR-0020). A build that is not a release may also use a clip
/// server on this computer (tools/serve_reels.py).
bool cloudEnabled(String baseUrl, {bool release = kReleaseMode}) {
  if (baseUrl.startsWith('https://')) return true;
  if (release) return false;
  final uri = Uri.tryParse(baseUrl);
  return uri != null && uri.scheme == 'http' && const {'localhost', '127.0.0.1'}.contains(uri.host);
}

/// Null on the web (it plays the address directly) and when there is no address.
final reelStoreProvider = FutureProvider<ReelStore?>((ref) async {
  final base = ref.watch(reelsBaseUrlProvider);
  if (kIsWeb || !cloudEnabled(base)) return null;
  final support = await getApplicationSupportDirectory();
  return ReelStore(
    directory: Directory('${support.path}${Platform.pathSeparator}reels'),
    baseUrl: base,
  );
});

/// When the last download failed; cloud clips are left out for [ReelCachePolicy.downFor].
class CloudDownNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void mark() => state = ref.read(clockProvider)();
}

final cloudDownProvider = NotifierProvider<CloudDownNotifier, DateTime?>(CloudDownNotifier.new);

/// The clips the recommender may choose from.
final availableReelsProvider = FutureProvider<List<Reel>>((ref) async {
  final all = await ref.watch(reelsProvider.future);
  final base = ref.watch(reelsBaseUrlProvider);
  final store = await ref.watch(reelStoreProvider.future);
  final failedAt = ref.watch(cloudDownProvider);
  return ReelCachePolicy.available(
    all,
    cached: store == null ? const {} : await store.cachedIds(),
    cloudEnabled: cloudEnabled(base),
    cloudDown: ReelCachePolicy.isDown(failedAt, ref.read(clockProvider)()),
  );
});

/// The size of the downloaded clips, for Cài đặt.
final reelCacheSizeProvider = FutureProvider.autoDispose<int>((ref) async {
  final store = await ref.watch(reelStoreProvider.future);
  return store == null ? 0 : store.sizeBytes();
});
