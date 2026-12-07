// 5.4 The web app (spec 038): a second entry widget chosen in main.dart when running in a browser.
// It shares data, providers and rules with the Android app but has its own theme, router and shell.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/web_strings.dart';
import '../providers/focus_session_provider.dart';
import '../theme/web_theme.dart';
import 'away/web_away_guard.dart';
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
      if (mounted) ref.read(focusSessionProvider.notifier).restore();
    });
  }

  @override
  Widget build(BuildContext context) {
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
      builder: (context, child) =>
          ThemeReveal(child: WebAwayGuard(child: child ?? const SizedBox.shrink())),
    );
  }
}
