// PITCH ONLY, never committed: DisGret with sample friends kept in memory, no Firebase and no
// network. Every person and picture here is made up. The data resets when the app restarts.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/hive_boxes.dart';
import 'data/mock_data.dart';
import 'data/models/friends.dart';
import 'data/models/milestone.dart';
import 'data/models/motivation_type.dart';
import 'data/models/user_profile.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'pitch/fake_auth_service.dart';
import 'pitch/fake_friends_store.dart';
import 'pitch/in_memory_remote_store.dart';
import 'providers/account_providers.dart';
import 'providers/friends_providers.dart';
import 'providers/tour_providers.dart';

typedef _Colour = (int, int, int);

/// A drawn scene standing in for a real photo.
Uint8List _scene(_Colour wall, _Colour floor, List<(int, int, int, int, _Colour)> boxes) {
  final picture = img.Image(width: 810, height: 1080);
  img.ColorRgb8 colour(_Colour c) => img.ColorRgb8(c.$1, c.$2, c.$3);
  img.fill(picture, color: colour(wall));
  img.fillRect(picture, x1: 0, y1: 700, x2: 809, y2: 1079, color: colour(floor));
  for (final (x1, y1, x2, y2, c) in boxes) {
    img.fillRect(picture, x1: x1, y1: y1, x2: x2, y2: y2, color: colour(c), radius: 24);
  }
  return img.encodeJpg(picture, quality: 85);
}

void _seed(FakeFriendsBackend db, String me) {
  final now = DateTime.now();
  db.addStudent(me, name: 'Linh', username: 'linh.hoc', code: 'LINH2345');

  void friend(String uid, String name, String mascot) {
    final profile = db.addStudent(uid, name: name, username: '$uid.hoc');
    db.profiles[uid] = profile.withLook(mascot: mascot, style: 'soft', worn: const {});
    db.makeFriends(me, uid);
  }

  friend('minh', 'Minh', 'crab');
  friend('vy', 'Vy', 'penguin');
  friend('khoa', 'Khoa', 'jellyfish');

  void photo(
    String id,
    String owner,
    Duration age,
    PhotoLabel label,
    String caption,
    Uint8List picture,
  ) {
    final created = now.subtract(age);
    db.photos[id] = FriendPhoto(
      id: id,
      owner: owner,
      to: [me],
      label: label,
      caption: caption,
      createdAt: created,
      expiresAt: created.add(const Duration(hours: 24)),
    );
    db.images[id] = picture;
  }

  photo(
    'p1',
    'minh',
    const Duration(minutes: 4),
    const PhotoLabel.session(25),
    'Xong chương 3 rồi!',
    _scene((236, 197, 148), (167, 105, 58), [
      (190, 330, 620, 700, (44, 63, 122)),
      (220, 360, 590, 660, (158, 212, 253)),
      (130, 700, 680, 735, (107, 57, 28)),
      (650, 560, 750, 690, (255, 255, 255)),
    ]),
  );
  photo(
    'p2',
    'vy',
    const Duration(minutes: 52),
    const PhotoLabel.session(45),
    'Học ở thư viện',
    _scene((214, 232, 246), (120, 150, 180), [
      (90, 140, 720, 190, (11, 76, 156)),
      (120, 40, 190, 140, (255, 138, 91)),
      (200, 20, 260, 140, (76, 201, 240)),
      (170, 600, 400, 720, (255, 255, 255)),
      (420, 600, 650, 720, (255, 244, 214)),
      (520, 480, 600, 600, (255, 138, 91)),
    ]),
  );
  photo(
    'p3',
    'khoa',
    const Duration(hours: 3),
    const PhotoLabel.milestone(MilestoneCategory.health),
    'Chạy đủ 5 km',
    _scene((173, 216, 255), (232, 128, 96), [
      (0, 760, 809, 790, (255, 255, 255)),
      (0, 880, 809, 910, (255, 255, 255)),
      (560, 90, 700, 230, (255, 221, 120)),
      (300, 420, 520, 700, (11, 76, 156)),
    ]),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  await Hive.initFlutter();
  await HiveBoxes.openAll();

  if (!ProfileRepository().isOnboardingDone) {
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  }
  // Every start: a session that just ended, so the send screen always has a label.
  await MockData.createDemoData(now: DateTime.now());

  final auth = FakeAuthService();
  final user = await auth.signUp('linh@example.com', 'matkhau123');
  await AccountRepository().setOwner(user.uid, user.email);
  final friends = FakeFriendsBackend();
  _seed(friends, user.uid);

  runApp(
    ProviderScope(
      overrides: [
        accountsAvailableProvider.overrideWithValue(true),
        authServiceProvider.overrideWithValue(auth),
        remoteStoreProvider.overrideWithValue(InMemoryRemoteStore()),
        friendsStoreProvider.overrideWithValue(
          FakeFriendsStore.following(friends, () => auth.currentUser?.uid ?? ''),
        ),
        guidedTourEnabledProvider.overrideWithValue(false),
      ],
      child: const DisGretApp(),
    ),
  );
}
