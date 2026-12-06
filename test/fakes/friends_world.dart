// 6.4 A signed-in student on fakes for the friends widget tests and reference pictures (spec 034):
// no Firebase, no network, no camera plugin.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/app.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/providers/friends_providers.dart';
import 'package:focus_app/providers/term_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' show Size;

import '../test_helpers.dart';
import 'account_overrides.dart';
import 'fake_auth_service.dart';
import 'fake_friends_store.dart';
import 'in_memory_remote_store.dart';

/// A drawn desk with a laptop and a cup, standing in for a real photo.
Uint8List deskPicture() {
  final picture = img.Image(width: 350, height: 360);
  img.fill(picture, color: img.ColorRgb8(236, 197, 148));
  void box(int x1, int y1, int x2, int y2, int r, int g, int b) =>
      img.fillRect(picture, x1: x1, y1: y1, x2: x2, y2: y2, color: img.ColorRgb8(r, g, b));
  box(0, 230, 349, 359, 167, 105, 58);
  box(90, 110, 260, 230, 44, 63, 122);
  box(102, 122, 248, 218, 158, 212, 253);
  box(62, 230, 288, 242, 107, 57, 28);
  box(280, 180, 316, 222, 255, 255, 255);
  return img.encodePng(picture);
}

class FriendsWorld {
  FriendsWorld(this.now) : db = FakeFriendsBackend(clock: () => now);

  DateTime now;
  final FakeFriendsBackend db;
  final FakeAuthService auth = FakeAuthService();
  final InMemoryRemoteStore remote = InMemoryRemoteStore();

  /// The signed-in student's id.
  late final String me;

  static const _email = 'linh@example.com';
  static const _password = 'matkhau123';

  /// Onboards the phone and, unless [guest], signs the student in.
  Future<void> prepare({bool guest = false}) async {
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    if (guest) return;
    final user = await auth.signUp(_email, _password);
    me = user.uid;
    await AccountRepository().setOwner(user.uid, user.email);
  }

  /// This student has turned friend sharing on.
  ShareProfile joinMe() => db.addStudent(me, name: 'Linh', username: 'linh.hoc', code: 'LINH2345');

  ShareProfile friend(String uid, String name) {
    final profile = db.addStudent(uid, name: name);
    db.makeFriends(me, uid);
    return profile;
  }

  FriendPhoto photoFrom(
    String owner,
    String id, {
    List<String>? to,
    Duration age = const Duration(minutes: 2),
    String caption = '',
  }) {
    final created = now.subtract(age);
    final photo = FriendPhoto(
      id: id,
      owner: owner,
      to: to ?? [me],
      label: const PhotoLabel.session(25),
      caption: caption,
      createdAt: created,
      expiresAt: created.add(const Duration(hours: 24)),
    );
    db.photos[id] = photo;
    db.images[id] = deskPicture();
    return photo;
  }

  List<Override> overrides() => [
    ...accountOverrides(auth, remote, friends: db),
    photoPrepProvider.overrideWithValue((bytes) async => bytes),
    photoPickerProvider.overrideWithValue((from) async => deskPicture()),
  ];

  Future<void> pump(WidgetTester tester, {Size size = smallPhone}) =>
      pumpApp(tester, size: size, clock: () => now, overrides: overrides());
}

ProviderContainer appContainer(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(DisGretApp)));

Future<void> goTo(WidgetTester tester, String location) async {
  appContainer(tester).read(routerProvider).go(location);
  await tester.pumpAndSettle();
}
