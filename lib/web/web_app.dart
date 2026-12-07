// 5.4 The web app (spec 038): a second entry widget chosen in main.dart when running in a browser.
// It shares data, providers and rules with the Android app but has its own theme, router and shell.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/web_strings.dart';
import '../providers/account_providers.dart';
import '../providers/focus_session_provider.dart';
import '../providers/friends_providers.dart';
import '../theme/web_theme.dart';
import 'away/web_away_guard.dart';
import 'data/web_prefs_repository.dart';
import 'router/web_router.dart';
import 'shell/theme_reveal.dart';
import 'web_providers.dart';

class DisGretWebApp extends ConsumerStatefulWidget {
  const DisGretWebApp({super.key});

  @override
  ConsumerState<DisGretWebApp> createState() => _DisGretWebAppState();
}

class _DisGretWebAppState extends ConsumerState<DisGretWebApp> {
  @override
  void initState() {
    super.initState();
    // A reload or a closed tab leaves a session behind (spec 038). After the first frame, because
    // restoring changes providers.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(focusSessionProvider.notifier).restore();
      // As soon as a student is known, also one already signed in: delete their expired photos
      // online (ADR-0019 has no TTL) and refresh what friends see.
      ref.listenManual(myUidProvider, (_, uid) {
        if (uid != null) unawaited(_openFriends());
      }, fireImmediately: true);
    });
  }

  Future<void> _openFriends() async {
    await ref.read(friendsActionsProvider).onAppOpen();
    if (mounted) ref.invalidate(myPhotosProvider);
  }

  Future<void> _syncLook(({String mascot, String style, Map<String, String> worn}) look) async {
    final service = ref.read(friendsServiceProvider);
    final profile = ref.read(friendAccountProvider).value?.profile;
    if (service == null || profile == null) return;
    try {
      await service.syncLook(
        profile,
        profile.withLook(mascot: look.mascot, style: look.style, worn: look.worn),
      );
    } on Exception catch (error) {
      debugPrint('Outfit not shared yet: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Accounts (spec 038 FR-030): keep the state alive so changes sync in the background, sync once
    // they are connected and again each time the tab is shown.
    ref.listen(accountStateProvider, (_, _) {});
    ref.listen(accountsAvailableProvider, (before, available) {
      if (available && before != true) unawaited(ref.read(accountActionsProvider).onAppStart());
    });
    ref.listen(webTabVisibleProvider, (_, visible) {
      if (!visible) return;
      unawaited(ref.read(accountActionsProvider).syncNow());
      unawaited(_openFriends());
    });
    // The outfit friends see follows the shop (ADR-0019), as on the phone.
    ref.listen(myLookProvider, (_, look) => unawaited(_syncLook(look)));
    ref.listen(friendAccountProvider, (_, _) => unawaited(_syncLook(ref.read(myLookProvider))));
    final reduceMotion = ref.watch(webPrefsProvider).contains(WebPref.reduceMotion);
    return MaterialApp.router(
      title: WebStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: WebTheme.light(),
      darkTheme: WebTheme.dark(),
      themeMode: ref.watch(webThemeModeProvider),
      routerConfig: ref.watch(webRouterProvider),
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(disableAnimations: media.disableAnimations || reduceMotion),
          child: ThemeReveal(child: WebAwayGuard(child: child ?? const SizedBox.shrink())),
        );
      },
    );
  }
}
