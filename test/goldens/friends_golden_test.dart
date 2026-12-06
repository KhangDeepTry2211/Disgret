// 6.4 Reference pictures of spec 034: consent, feed, sending, managing, both profiles and the
// milestone screen of a signed-in student, light and dark. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/friends_rules.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/milestone_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes/friends_world.dart';
import '../test_helpers.dart';

const Size _board = Size(390, 844);

void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  late FriendsWorld world;

  group('friends', () {
    setUp(() async {
      await openMemoryBoxes();
      world = FriendsWorld(DateTime(2026, 12, 1, 15));
      await world.prepare();
    });

    tearDown(() async => Hive.close());

    /// SVG assets and photos decode asynchronously.
    Future<void> settle(WidgetTester tester) async {
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
    }

    for (final brightness in Brightness.values) {
      Future<void> start(WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await world.pump(tester, size: _board);
      }

      Future<void> shot(WidgetTester tester, String picture) async {
        await settle(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('friends_${picture}_${brightness.name}.png'),
        );
      }

      testWidgets('Hôm nay with Bạn bè on the bar, ${brightness.name}', (tester) async {
        // Option A (lead, 2026-12-06): two tabs either side of the hold button, Bạn bè fourth,
        // Cài đặt as a round button on the band beside Góc của Gret.
        world.joinMe();
        await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Tương lai'));
        await HabitRepository().save(
          Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 25, startDate: world.now),
        );
        await start(tester);

        await shot(tester, 'today');
      });

      testWidgets("a friend's photos as stories, ${brightness.name}", (tester) async {
        // "Rạn san hô của nhóm", phase 2 (2026-12-06): the story viewer over the tab bar.
        world.joinMe();
        world.friend('minh', 'Minh');
        world.photoFrom('minh', 'p0', age: const Duration(hours: 1));
        world.photoFrom('minh', 'p1', caption: 'Xong chương 3 rồi!');
        await start(tester);

        await goTo(tester, AppRoutes.friendMoments('minh'));
        await shot(tester, 'moments');
      });

      testWidgets('consent, ${brightness.name}', (tester) async {
        await start(tester);

        await goTo(tester, AppRoutes.friends);

        await shot(tester, 'consent');
      });

      testWidgets('feed and its end, ${brightness.name}', (tester) async {
        world.joinMe();
        world.friend('minh', 'Minh');
        world.friend('vy', 'Vy');
        world.photoFrom('minh', 'p1', caption: 'Xong chương 3 rồi!');
        await start(tester);

        await goTo(tester, AppRoutes.friends);
        await shot(tester, 'feed');

        await tester.drag(find.byKey(const ValueKey('friends-feed')), const Offset(0, -600));
        await shot(tester, 'feed_end');
      });

      testWidgets('sending, ${brightness.name}', (tester) async {
        world.joinMe();
        world.friend('minh', 'Minh');
        world.friend('vy', 'Vy');
        await SessionRepository().save(
          Session(
            id: 's1',
            habitId: 'h1',
            start: DateTime(2026, 12, 1, 14, 30),
            end: DateTime(2026, 12, 1, 14, 55),
            plannedMinutes: 25,
            focusedSeconds: 25 * 60,
            distractionCount: 0,
          ),
        );
        await start(tester);

        await goTo(tester, AppRoutes.friendsPost);
        await shot(tester, 'post_empty');

        await tapAndSettle(tester, find.text(AppStrings.postPick));
        await shot(tester, 'post');

        await tester.drag(find.byKey(const ValueKey('friends-post')), const Offset(0, -700));
        await shot(tester, 'post_end');
      });

      testWidgets('managing people, ${brightness.name}', (tester) async {
        world.joinMe();
        world.friend('minh', 'Minh');
        world.db.addStudent('khoa', name: 'Khoa');
        world.db.friendships[FriendsRules.pairId(world.me, 'khoa')] = Friendship(
          a: 'khoa',
          b: world.me,
          from: 'khoa',
          createdAt: world.now,
        );
        world.db.requests['minh_m9'] = ConfirmRequest(
          owner: 'minh',
          friend: world.me,
          milestoneId: 'm9',
          title: 'Chạy liên tục 5 km',
          category: MilestoneCategory.health,
          achievedAt: DateTime(2026, 11, 30),
          createdAt: world.now,
        );
        await start(tester);

        await goTo(tester, AppRoutes.friendsManage);

        await shot(tester, 'manage');
      });

      testWidgets('profiles, ${brightness.name}', (tester) async {
        // "Rạn san hô của nhóm", phase 3 (2026-12-06): the sea band with the big mascot,
        // milestones as highlight circles, photos as a 3:4 grid.
        world.joinMe();
        world.friend('minh', 'Minh');
        world.photoFrom('minh', 'p1', caption: 'Xong chương 3 rồi!');
        world.photoFrom('minh', 'p2', age: const Duration(hours: 3));
        for (final (id, title, category) in const [
          ('m1', 'Đạt 8.0 môn Toán rời rạc', MilestoneCategory.study),
          ('m2', 'Chạy 5 km', MilestoneCategory.health),
        ]) {
          await MilestoneRepository().save(
            Milestone(
              id: id,
              title: title,
              due: world.now,
              createdAt: DateTime(2026, 11),
              category: category,
              achievedAt: DateTime(2026, 11, 28),
            ),
          );
        }
        for (var i = 0; i < 5; i++) {
          world.photoFrom(
            world.me,
            'mine$i',
            to: ['minh'],
            age: Duration(hours: i + 1),
          );
        }
        world.db.milestones['minh'] = {
          'm1': PublicMilestone(
            id: 'm1',
            title: 'Đạt 8.0 môn Toán rời rạc',
            category: MilestoneCategory.study,
            achievedAt: DateTime(2026, 11, 20),
            friendConfirmed: true,
          ),
        };
        await start(tester);

        await goTo(tester, AppRoutes.friendsMe);
        await shot(tester, 'me');

        await goTo(tester, AppRoutes.friendProfile('minh'));
        await shot(tester, 'friend');
      });

      testWidgets('a milestone to show off, ${brightness.name}', (tester) async {
        world.joinMe();
        world.friend('minh', 'Minh');
        await MilestoneRepository().save(
          Milestone(
            id: 'm1',
            title: 'Đạt 8.0 môn Toán rời rạc',
            due: world.now,
            createdAt: DateTime(2026, 11),
            category: MilestoneCategory.study,
            achievedAt: DateTime(2026, 12),
            provedByPhoto: true,
          ),
        );
        await MilestoneRepository().savePhoto('m1', deskPicture());
        await start(tester);

        await goTo(tester, AppRoutes.milestoneDone('m1'));
        await shot(tester, 'milestone');

        await tester.drag(find.byKey(const ValueKey('milestone-done-list')), const Offset(0, -600));
        await shot(tester, 'milestone_end');
      });
    }
  });
}
