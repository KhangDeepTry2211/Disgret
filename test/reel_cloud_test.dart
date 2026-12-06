// 1.4 A library clip in the motivation step (spec 035): played from the phone once downloaded,
// replaced by a clip from the app when it cannot be had, never leaving the student waiting.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/app.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/reel_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/main_shell.dart';
import 'package:focus_app/services/reel_store.dart';
import 'package:focus_app/widgets/reels_done_view.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart' show Scrollable, ValueKey;
import 'package:hive/hive.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

/// A store that answers at once: the file, or null as when the download failed.
class _FakeStore extends ReelStore {
  _FakeStore(this.answer)
    : super(directory: Directory('unused'), baseUrl: 'https://clips.example.test');

  final File? answer;
  final List<String> asked = [];
  int size = 0;
  int clears = 0;

  @override
  Future<int> sizeBytes() async => size;

  @override
  Future<void> clear() async {
    clears++;
    size = 0;
  }

  // The real ones read the disk, which a widget test's clock cannot wait for.
  @override
  Future<Set<String>> cachedIds() async => {};

  @override
  Future<File?> ensure(Reel reel) async {
    asked.add(reel.id);
    return answer;
  }
}

Reel _cloud(String id, {List<String> tags = const ['career']}) => Reel.fromMap({
  'id': id,
  'title': 'Clip $id',
  'tags': tags,
  'lengthSec': 20,
  'context': ['start', 'distracted'],
  'source': 'cloud',
  'url': 'clips/$id.mp4',
  'bytes': 12,
  'sha256': 'ab' * 32,
});

void main() {
  late FakeVideoPlayerPlatform player;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() async {
    await openMemoryBoxes();
    player = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = player;
    await ProfileRepository().completeOnboarding(
      const UserProfile(
        motivationTypes: [MotivationType.career, MotivationType.money],
        preferredReelLength: 30,
      ),
    );
  });

  tearDown(() async => Hive.close());

  /// The clips of the app that carry [ids].
  List<Reel> inApp(Set<String> ids) => [
    for (final reel in testReels)
      if (ids.contains(reel.id)) reel,
  ];

  Future<void> open(
    WidgetTester tester, {
    required List<Reel> reels,
    required _FakeStore store,
    bool enabled = true,
  }) async {
    await pumpApp(
      tester,
      reels: reels,
      overrides: [
        reelsBaseUrlProvider.overrideWithValue(enabled ? 'https://clips.example.test' : ''),
        reelStoreProvider.overrideWith((ref) => enabled ? store : null),
      ],
    );
    GoRouter.of(tester.element(find.byType(MainShell)))
        .push(AppRoutes.motivationFor(ReelContext.start));
    await tester.pumpAndSettle();
  }

  testWidgets('a library clip is played from the downloaded file', (tester) async {
    final store = _FakeStore(File('cache/k900.mp4'));

    await open(tester, reels: [_cloud('k900')], store: store);

    expect(store.asked, ['k900']);
    expect(player.createdAssets.single, endsWith('k900.mp4'));
    expect(find.text('Clip k900'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a clip that cannot be had is replaced by one from the app', (tester) async {
    final store = _FakeStore(null);
    // It carries both reasons, so it leads the dose of three and one more clip of the app is
    // left over to take its place.
    final reels = [
      _cloud('k900', tags: ['career', 'money']),
      ...inApp({'r1', 'r3', 'r5', 'r4'}),
    ];

    await open(tester, reels: reels, store: store);

    expect(store.asked, ['k900']);
    expect(player.createdAssets, isNotEmpty);
    expect(player.createdAssets.every((asset) => asset.startsWith('assets/reels/')), isTrue);
    expect(find.text('Clip k900'), findsNothing);
    final container = ProviderScope.containerOf(tester.element(find.byType(DisGretApp)));
    expect(container.read(cloudDownProvider), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without an address only the clips of the app are chosen', (tester) async {
    final store = _FakeStore(File('cache/k900.mp4'));

    await open(
      tester,
      reels: [
        _cloud('k900', tags: ['career', 'money']),
        ...inApp({'r1', 'r3'}),
      ],
      store: store,
      enabled: false,
    );

    expect(store.asked, isEmpty);
    expect(player.createdAssets.every((asset) => asset.startsWith('assets/reels/')), isTrue);
  });

  testWidgets('a lone library clip that fails closes the dose, the student can still go on', (
    tester,
  ) async {
    final store = _FakeStore(null);

    await open(tester, reels: [_cloud('k900')], store: store);

    // Same as a clip that cannot be played: the dose closes and studying can start.
    expect(find.byType(ReelsDoneView), findsOneWidget);
    expect(player.createdAssets, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cài đặt shows what the downloaded clips take and removes them', (tester) async {
    final store = _FakeStore(null)..size = 42 * 1000 * 1000;
    await pumpApp(
      tester,
      overrides: [
        reelsBaseUrlProvider.overrideWithValue('https://clips.example.test'),
        reelStoreProvider.overrideWith((ref) => store),
      ],
    );
    GoRouter.of(tester.element(find.byType(MainShell))).push(AppRoutes.settings);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('downloaded-clips')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(AppStrings.reelCacheSize(42)), findsOneWidget);
    await tapAndSettle(tester, find.text(AppStrings.reelCacheClear));

    expect(store.clears, 1);
    expect(find.text(AppStrings.reelCacheSize(0)), findsOneWidget);
  });

  testWidgets('Cài đặt has no row for clips without an address', (tester) async {
    await pumpApp(tester);
    GoRouter.of(tester.element(find.byType(MainShell))).push(AppRoutes.settings);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('downloaded-clips')), findsNothing);
  });

  test('the clock of the app tells when the cloud was last down', () {
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 9))],
    );
    addTearDown(container.dispose);

    container.read(cloudDownProvider.notifier).mark();

    expect(container.read(cloudDownProvider), DateTime(2026, 12, 4, 9));
  });
}
