// 5.1 Điều hướng bằng go_router.
// Three tabs (Hôm nay / Thói quen / Tiến độ), plus Bạn bè when signed in (spec 034); motivation,
// focus session and summary are full screen (ADR-0002,
// specs/001-today-single-study-entry/contracts/navigation.md).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/reel.dart';
import '../providers/account_providers.dart';
import '../providers/app_providers.dart';
import '../providers/focus_session_provider.dart';
import '../providers/friends_providers.dart';
import '../providers/term_providers.dart';
import '../screens/account_screen.dart';
import '../screens/blocked_apps_screen.dart';
import '../screens/diji_back_screen.dart';
import '../screens/diji_pick_screen.dart';
import '../screens/diji_preview_screen.dart';
import '../screens/diji_settings_screen.dart';
import '../screens/focus_screen.dart';
import '../screens/milestones/milestone_done_screen.dart';
import '../screens/milestones/milestone_form_screen.dart';
import '../screens/milestones/milestones_screen.dart';
import '../screens/terms/final_screen.dart';
import '../screens/terms/midterm_screen.dart';
import '../screens/terms/term_setup_screen.dart';
import '../screens/terms/terms_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/friends/friend_profile_screen.dart';
import '../screens/friends/friends_manage_screen.dart';
import '../screens/friends/friends_post_screen.dart';
import '../screens/friends/friends_screen.dart';
import '../screens/friends/my_profile_screen.dart';
import '../screens/habit_detail_screen.dart';
import '../screens/habit_form_screen.dart';
import '../screens/habits_screen.dart';
import '../screens/my_habits_screen.dart';
import '../screens/main_shell.dart';
import '../screens/gret_corner_screen.dart';
import '../screens/gret_shop_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/quiz_screen.dart';
import '../screens/sea_map_screen.dart';
import '../screens/motivation_screen.dart';
import '../screens/reset_break_permissions_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/sign_in_screen.dart';
import '../screens/sign_up_screen.dart';
import '../screens/progress_screen.dart';
import '../screens/summary_screen.dart';
import '../screens/today_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String onboarding = '/onboarding';

  // 3 tabs (contracts/navigation.md).
  static const String today = '/today';
  static const String habits = '/habits';
  static const String progress = '/progress';

  /// 6.4 Bạn bè (spec 034, contracts/friends-ui.md): the fourth tab and the screens above it.
  static const String friends = '/friends';
  static const String friendsMe = '/friends/me';
  static const String friendsManage = '/friends-manage';
  static const String friendsPost = '/friends-post';

  static String friendProfile(String uid) => '$friends/user/${Uri.encodeComponent(uid)}';

  /// Posting with the label of milestone [id] preselected.
  static String friendsPostMilestone(String id) =>
      Uri(path: friendsPost, queryParameters: {'milestone': id}).toString();

  // Full-screen routes, no tab bar.
  static const String motivation = '/motivation';
  static const String focus = '/focus';
  static const String summary = '/summary';

  static const String settings = '/settings';
  static const String quiz = '/quiz';

  /// Query value of [quiz] for the extra part only.
  static const String quizExtraPart = 'extra';
  static const String quizExtra = '$quiz?part=$quizExtraPart';
  static const String resetBreakPermissions = '/reset-break-permissions';
  static const String blockedApps = '/blocked-apps';
  static const String habitDetailPath = '/habit/:id';
  static const String habitFormPath = '/habit-form';
  static const String myHabits = '/my-habits';

  /// 6.3 Tài khoản (spec 016, contracts/account-ui.md).
  static const String account = '/account';
  static const String accountSignIn = '/account/sign-in';
  static const String accountSignUp = '/account/sign-up';
  static const String accountForgotPassword = '/account/forgot-password';

  /// Sign-in with the email filled in.
  static String accountSignInWith(String email) =>
      Uri(path: accountSignIn, queryParameters: {'email': email}).toString();

  /// 5.4 Góc của Gret: wardrobe, seas and mascots (spec 004).
  static const String gretCorner = '/gret-corner';

  /// 5.4 Cửa hàng (spec 031).
  static const String gretShop = '/gret-corner/shop';

  /// The shop on one tab: "mascots", "wardrobe" or "sea".
  static String gretShopFor(String tab) => '$gretShop?tab=$tab';

  /// 3.5 Diji (spec 032): settings, the one clip and the way back.
  static const String dijiSettings = '/diji/settings';
  static const String dijiPick = '/diji/pick';
  static const String dijiBack = '/diji/back';

  /// "Xem thử" (spec 037): sample notifications of each tone.
  static const String dijiPreview = '/diji/preview';

  /// Diji's clip [reelId], watched after a distraction.
  static String dijiClip(String reelId) =>
      '${motivationFor('distracted')}&reel=${Uri.encodeQueryComponent(reelId)}&from=diji';

  /// 3.5 Dizzy's "Nhận động lực" from a start nudge (spec 037, ADR-0022): the same one clip, with
  /// no running session; it ends on Hôm nay.
  static const String dijiPickDaily = '/diji/pick?daily=1';
  static String dijiDailyClip(String reelId) =>
      '${motivationFor('distracted')}&reel=${Uri.encodeQueryComponent(reelId)}&from=$dijiDailyFrom';
  static const String dijiDailyFrom = 'diji_daily';

  /// 4.3, 4.4 Term goals and real-life milestones (spec 033), reached from Tiến độ.
  static const String terms = '/terms';
  static const String termNew = '/terms/new';
  static const String milestones = '/milestones';
  static const String milestoneNew = '/milestones/new';

  static String termMidterm(String subjectId) => '/terms/midterm/$subjectId';

  static String termFinal(String subjectId) => '/terms/final/$subjectId';

  static String milestoneDone(String id) => '/milestones/done/$id';

  /// 5.5 Bản đồ biển, full screen (spec 005).
  static const String seaMap = '/sea-map';

  /// 1.4 Motivation step with a context: "start" (before a session) or "distracted" (after one).
  static String motivationFor(String reelContext) => '$motivation?context=$reelContext';

  /// 4.2 Màn chi tiết một thói quen.
  static String habitDetail(String habitId) => '/habit/$habitId';

  /// 4.1 Tạo thói quen mới trong mục tiêu [goalId], hoặc sửa nếu có [habitId].
  static String habitForm(String goalId, [String? habitId]) =>
      Uri(path: habitFormPath, queryParameters: {'goal': goalId, 'habit': ?habitId}).toString();
}

/// Navigator gốc, để phản hồi nhắc (3.3) hiện được dù người dùng đang ở màn nào.
final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final profile = ref.read(profileRepositoryProvider);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.today,
    // Unknown paths (removed routes, or typed on web) go to Hôm nay.
    onException: (context, state, router) => router.go(AppRoutes.today),
    // First launch goes to onboarding; later launches go straight to Hôm nay.
    redirect: (context, state) {
      final location = state.matchedLocation;
      final atOnboarding = location == AppRoutes.onboarding;
      // 6.3 Account screens exist only when accounts are available (FR-003); "Đã có tài khoản?"
      // on onboarding's first page opens them before the intro is done.
      final atAccount = location.startsWith(AppRoutes.account);
      if (atAccount && !ref.read(accountsAvailableProvider)) {
        return profile.isOnboardingDone ? AppRoutes.settings : AppRoutes.onboarding;
      }
      if (!profile.isOnboardingDone && !atOnboarding && !atAccount) return AppRoutes.onboarding;
      if (profile.isOnboardingDone && atOnboarding) return AppRoutes.today;

      final phase = ref.read(focusSessionProvider).phase;
      // Màn Tổng kết chỉ có nghĩa khi vừa có phiên học kết thúc.
      if (location == AppRoutes.summary && phase != FocusPhase.finished) return AppRoutes.today;
      // The session screen only opens while a session runs (breaks included).
      if (location == AppRoutes.focus && phase != FocusPhase.running) return AppRoutes.today;
      if (location == AppRoutes.motivation) {
        final isDistracted = state.uri.queryParameters['context'] == ReelContext.distracted;
        // "distracted" needs a running session; "start" while running goes to that session.
        final fromDaily = state.uri.queryParameters['from'] == AppRoutes.dijiDailyFrom;
        if (isDistracted && phase != FocusPhase.running && !fromDaily) return AppRoutes.today;
        if (!isDistracted && phase == FocusPhase.running) return AppRoutes.focus;
      }
      // Diji's clip and return screens belong to a running session.
      final isDijiStep = location == AppRoutes.dijiPick || location == AppRoutes.dijiBack;
      final isDailyPick =
          location == AppRoutes.dijiPick && state.uri.queryParameters['daily'] == '1';
      if (isDijiStep && phase != FocusPhase.running && !isDailyPick) return AppRoutes.today;
      // Reset break exists on Android only; typed on web it goes to Hôm nay.
      final isResetBreakRoute =
          location == AppRoutes.resetBreakPermissions || location == AppRoutes.blockedApps;
      if (isResetBreakRoute && !ref.read(nativeBridgeProvider).isSupported) return AppRoutes.today;
      // 6.4 Friends exist only for a signed-in student (spec 034 FR-001).
      if (location.startsWith(AppRoutes.friends) && ref.read(myUidProvider) == null) {
        return AppRoutes.today;
      }
      // 4.3, 4.4 A subject or milestone that is not there leads back to its list (spec 033).
      final segments = state.uri.pathSegments;
      if (segments.length == 3 && segments.first == 'terms') {
        final known = ref.read(termsProvider).any((term) => term.subject(segments.last) != null);
        if (!known) return AppRoutes.terms;
      }
      if (segments.length == 3 && segments.first == 'milestones') {
        final known = ref
            .read(milestonesProvider)
            .any((item) => item.id == segments.last && item.isAchieved);
        if (!known) return AppRoutes.milestones;
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.onboarding, builder: (context, state) => const OnboardingScreen()),
      // Three bottom tabs (ADR-0002); each keeps its state when switching.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.today, builder: (context, state) => const TodayScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.habits, builder: (context, state) => const HabitsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          // The profiles keep the tab bar, as on the Profile board.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.friends,
                builder: (context, state) => const FriendsScreen(),
                routes: [
                  GoRoute(path: 'me', builder: (context, state) => const MyProfileScreen()),
                  GoRoute(
                    path: 'user/:uid',
                    builder: (context, state) =>
                        FriendProfileScreen(uid: state.pathParameters['uid']!),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Các màn này nằm ngoài tab nên chiếm toàn màn hình.
      // Motivation step: a bounded dose of reels (spec 002).
      GoRoute(
        path: AppRoutes.motivation,
        builder: (context, state) => MotivationScreen(
          reelContext: state.uri.queryParameters['context'] ?? ReelContext.start,
          reelId: state.uri.queryParameters['reel'],
          fromDiji: state.uri.queryParameters['from'] == 'diji',
        ),
      ),
      GoRoute(path: AppRoutes.dijiPreview, builder: (context, state) => const DijiPreviewScreen()),
      GoRoute(
        path: AppRoutes.dijiSettings,
        builder: (context, state) => const DijiSettingsScreen(),
      ),
      GoRoute(path: AppRoutes.terms, builder: (context, state) => const TermsScreen()),
      GoRoute(path: AppRoutes.termNew, builder: (context, state) => const TermSetupScreen()),
      GoRoute(
        path: '/terms/midterm/:subject',
        builder: (context, state) => MidtermScreen(subjectId: state.pathParameters['subject']!),
      ),
      GoRoute(
        path: '/terms/final/:subject',
        builder: (context, state) => FinalScreen(subjectId: state.pathParameters['subject']!),
      ),
      GoRoute(path: AppRoutes.milestones, builder: (context, state) => const MilestonesScreen()),
      GoRoute(
        path: AppRoutes.milestoneNew,
        builder: (context, state) => const MilestoneFormScreen(),
      ),
      GoRoute(
        path: '/milestones/done/:id',
        builder: (context, state) => MilestoneDoneScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.friendsManage,
        builder: (context, state) => const FriendsManageScreen(),
      ),
      GoRoute(
        path: AppRoutes.friendsPost,
        builder: (context, state) =>
            FriendsPostScreen(milestoneId: state.uri.queryParameters['milestone']),
      ),
      GoRoute(
        path: AppRoutes.dijiPick,
        builder: (context, state) =>
            DijiPickScreen(daily: state.uri.queryParameters['daily'] == '1'),
      ),
      GoRoute(path: AppRoutes.dijiBack, builder: (context, state) => const DijiBackScreen()),
      GoRoute(path: AppRoutes.focus, builder: (context, state) => const FocusScreen()),
      GoRoute(path: AppRoutes.summary, builder: (context, state) => const SummaryScreen()),
      GoRoute(path: AppRoutes.settings, builder: (context, state) => const SettingsScreen()),
      GoRoute(
        path: AppRoutes.quiz,
        // `?part=extra` opens "Giúp app hiểu bạn hơn" (spec 015 FR-012).
        builder: (context, state) =>
            QuizScreen(extraOnly: state.uri.queryParameters['part'] == AppRoutes.quizExtraPart),
      ),
      GoRoute(
        path: AppRoutes.resetBreakPermissions,
        builder: (context, state) => const ResetBreakPermissionsScreen(),
      ),
      GoRoute(path: AppRoutes.blockedApps, builder: (context, state) => const BlockedAppsScreen()),
      GoRoute(path: AppRoutes.myHabits, builder: (context, state) => const MyHabitsScreen()),
      GoRoute(path: AppRoutes.gretCorner, builder: (context, state) => const GretCornerScreen()),
      GoRoute(
        path: AppRoutes.gretShop,
        // An unknown or missing tab opens Tủ đồ.
        builder: (context, state) => GretShopScreen(
          initialTab:
              GretShopTab.values.asNameMap()[state.uri.queryParameters['tab']] ??
              GretShopTab.wardrobe,
        ),
      ),
      GoRoute(path: AppRoutes.seaMap, builder: (context, state) => const SeaMapScreen()),
      GoRoute(path: AppRoutes.account, builder: (context, state) => const AccountScreen()),
      GoRoute(
        path: AppRoutes.accountSignIn,
        builder: (context, state) => SignInScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(path: AppRoutes.accountSignUp, builder: (context, state) => const SignUpScreen()),
      GoRoute(
        path: AppRoutes.accountForgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.habitDetailPath,
        builder: (context, state) => HabitDetailScreen(habitId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.habitFormPath,
        builder: (context, state) => HabitFormScreen(
          goalId: state.uri.queryParameters['goal'] ?? '',
          habitId: state.uri.queryParameters['habit'],
        ),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
