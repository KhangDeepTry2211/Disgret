// 6.3 The display name never leaves the device (ADR-0012, ADR-0013), and editing it, or having none,
// never changes what the account holds. A "device" is the set of Hive boxes; the account is the
// in-memory remote store shared between them.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/sync_journal.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/services/sync_engine.dart';
import 'package:hive/hive.dart';

import 'fakes/fake_auth_service.dart';
import 'fakes/in_memory_remote_store.dart';
import 'test_helpers.dart';

const _email = 'an@example.com';
const _password = 'matkhau123';

void main() {
  late FakeAuthService auth;
  late InMemoryRemoteStore remote;

  setUp(() async {
    await openMemoryBoxes();
    auth = FakeAuthService()..addUser(_email, _password);
    remote = InMemoryRemoteStore();
  });
  tearDown(() async => Hive.close());

  SyncEngine engine() => SyncEngine(
    auth: auth,
    remote: remote,
    journal: SyncJournal.shared,
    account: AccountRepository(),
  );

  Future<void> signIn([MergeChoice? choice]) async {
    final user = await auth.signIn(_email, _password);
    await engine().firstLogin(user, choice: choice);
  }

  Future<void> setName(String name) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(profileProvider.notifier).setDisplayName(name);
  }

  /// Empties the boxes: the same account on another phone or browser.
  Future<void> otherDevice() async {
    await auth.signOut();
    await HiveBoxes.clearUserData();
  }

  /// The profile record the account holds.
  Map<Object?, Object?> online() =>
      remote.accounts.values.single.values.firstWhere((r) => r.key == 'user').data!['value']
          as Map<Object?, Object?>;

  Future<void> phoneWithQuizAndName() async {
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await setName('Khôi');
    await signIn();
  }

  test('the name is never uploaded: not at first sign-in, not after an edit', () async {
    await phoneWithQuizAndName();
    expect(online(), isNot(contains('displayName')));
    expect(online()['motivationTypes'], ['career']);

    await setName('Khôi Lê');
    await engine().syncNow();
    expect(online(), isNot(contains('displayName')));
    expect(ProfileRepository().profile?.displayName, 'Khôi Lê');
  });

  test('a fresh browser with no name or an empty one changes nothing online', () async {
    await phoneWithQuizAndName();
    final before = Map.of(online());
    await otherDevice();

    await setName('');
    await signIn();
    await engine().syncNow();
    expect(online(), before);
    expect(ProfileRepository().profile?.motivationTypes, [MotivationType.career]);
    expect(ProfileRepository().profile?.displayName, isEmpty);
  });

  test('a name typed before signing in stays, and the quiz still arrives', () async {
    await phoneWithQuizAndName();
    final before = Map.of(online());
    await otherDevice();

    await setName('An trên web');
    await signIn();
    await engine().syncNow();
    expect(online(), before);
    expect(ProfileRepository().profile?.displayName, 'An trên web');
    expect(ProfileRepository().profile?.motivationTypes, [MotivationType.career]);
  });

  test('quiz answers still sync after the name was edited', () async {
    await phoneWithQuizAndName();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await setName('Khôi Lê');
    await container.read(profileProvider.notifier).saveQuizAnswers({
      'why': ['x'],
    });
    await engine().syncNow();
    expect((online()['quizAnswers'] as Map)['why'], ['x']);
  });
}
