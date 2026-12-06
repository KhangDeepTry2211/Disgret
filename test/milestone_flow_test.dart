// 4.4 Real-life milestones on screen (spec 033 user story 3): create, wait three days, confirm
// with a photo or without, and delete the photo while the pearls stay.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/milestone_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/gret_corner_providers.dart';
import 'package:focus_app/providers/term_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

/// A 1×1 PNG.
final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJg'
  'gg==',
);

void main() {
  late DateTime now;

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime(2026, 9, 7, 15);
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.family], preferredReelLength: 30),
    );
  });

  tearDown(() async => Hive.close());

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      size: _phone,
      clock: () => now,
      overrides: [photoPickerProvider.overrideWithValue((from) async => _photo)],
    );
    await tapAndSettle(tester, find.widgetWithText(NavigationDestination, 'Tiến độ'));
    await tapAndSettle(tester, find.byKey(const ValueKey('progress-milestones')));
  }

  Milestone saved({bool wantsPhoto = true}) => Milestone(
    id: 'm1',
    title: 'Đạt IELTS 6.5',
    due: DateTime(2026, 12, 20),
    createdAt: DateTime(2026, 9, 1),
    category: MilestoneCategory.study,
    wantsPhoto: wantsPhoto,
  );

  testWidgets('create a milestone; it cannot be marked for three days', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byTooltip(AppStrings.milestoneAdd));

    // A name is required.
    await tester.scrollUntilVisible(
      find.text(AppStrings.milestoneCreate),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndSettle(tester, find.text(AppStrings.milestoneCreate));
    await tester.scrollUntilVisible(
      find.text(AppStrings.milestoneNameRequired),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), 'Chạy 5 km');
    await tester.scrollUntilVisible(
      find.text(AppStrings.milestoneCreate),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndSettle(tester, find.text(AppStrings.milestoneCreate));

    final item = MilestoneRepository().getAll().single;
    expect((item.title, item.createdAt), ('Chạy 5 km', DateTime(2026, 9, 7)));
    expect(find.text(AppStrings.milestoneWait('10/09/2026')), findsOneWidget);
    await tapAndSettle(tester, find.text(AppStrings.milestoneWait('10/09/2026')));
    expect(find.text(AppStrings.milestoneConfirmTitle), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with a photo: +20, and deleting the photo keeps the pearls', (tester) async {
    await MilestoneRepository().save(saved());
    await open(tester);
    final before = container(tester).read(pearlsEarnedProvider);

    await tapAndSettle(tester, find.text(AppStrings.milestoneMark));
    await tapAndSettle(tester, find.text(AppStrings.milestonePickLibrary));

    expect(find.text(AppStrings.milestoneDoneTitle('Đạt IELTS 6.5')), findsOneWidget);
    expect(MilestoneRepository().photo('m1'), _photo);
    expect(container(tester).read(pearlsEarnedProvider), before + 20);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text(AppStrings.milestonePhotoDelete),
      150,
      scrollable: scrollable,
    );
    await tapAndSettle(tester, find.text(AppStrings.milestonePhotoDelete));
    await tapAndSettle(tester, find.text(AppStrings.milestonePhotoDelete).last);

    expect(MilestoneRepository().photo('m1'), isNull);
    expect(find.text(AppStrings.milestonePhotoKept), findsNothing);
    expect(container(tester).read(pearlsEarnedProvider), before + 20);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a photo milestone confirmed without a photo earns +10', (tester) async {
    await MilestoneRepository().save(saved());
    await open(tester);
    final before = container(tester).read(pearlsEarnedProvider);

    await tapAndSettle(tester, find.text(AppStrings.milestoneMark));
    await tapAndSettle(tester, find.text(AppStrings.milestoneWithoutPhoto));

    expect(MilestoneRepository().photo('m1'), isNull);
    expect(container(tester).read(pearlsEarnedProvider), before + 10);
    // Achieved ones move to their own list and cannot be removed.
    await tapAndSettle(tester, find.text(AppStrings.done));
    await tapAndSettle(tester, find.text(AppStrings.milestoneAchievedTab));
    expect(find.text('Đạt IELTS 6.5'), findsOneWidget);
    expect(find.byTooltip(AppStrings.milestoneRemove), findsNothing);
  });

  testWidgets('nothing needs a friend or sharing; an unachieved one can be removed', (
    tester,
  ) async {
    await MilestoneRepository().save(saved(wantsPhoto: false));
    await open(tester);

    expect(find.textContaining('Bạn xác nhận'), findsNothing);
    expect(find.textContaining('Chia sẻ'), findsNothing);
    await tapAndSettle(tester, find.byTooltip(AppStrings.milestoneRemove));
    await tapAndSettle(tester, find.text(AppStrings.milestoneRemove).last);

    expect(MilestoneRepository().getAll(), isEmpty);
    expect(find.text(AppStrings.milestoneNone), findsOneWidget);
  });

  testWidgets('reminders follow the records and the Diji switch; a tap opens Tiến độ', (
    tester,
  ) async {
    await MilestoneRepository().save(saved());
    final diji = FakeDijiNotifications();
    await pumpApp(tester, size: _phone, clock: () => now, diji: diji);

    expect(diji.plan.single.at, DateTime(2026, 12, 17, 18));
    diji.tapPlan();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('progress-milestones')), findsOneWidget);

    container(tester).read(routerProvider).push(AppRoutes.dijiSettings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('diji-plan')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndSettle(tester, find.byKey(const ValueKey('diji-plan')));

    expect(diji.plan, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
