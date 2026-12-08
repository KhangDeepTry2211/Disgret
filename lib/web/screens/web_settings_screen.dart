// 5.4 Account and settings of the web (spec 038 T036, T054): account, share profile, the name this
// browser greets, theme and motion, and what happens when the student leaves Focus. The browser's
// notification question is asked here, from a press, and nowhere else (FR-021).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/daily_goal.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_core_strings.dart';
import '../../l10n/web_onboarding_strings.dart';
import '../../l10n/web_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/web_theme.dart';
import '../account/web_account_cards.dart';
import '../away/tab_presence.dart';
import '../data/web_onboarding.dart';
import '../data/web_prefs_repository.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../web_providers.dart';
import '../widgets/web_button.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';

class WebSettingsScreen extends ConsumerWidget {
  const WebSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    const account = [WebAccountCard(), WebProfileCard(), _NameCard(), _MinutesCard(), _SetupCard()];
    const device = [_LookCard(), _AwayCard()];
    return WebPage(
      title: WebStrings.settingsTitle,
      children: [
        if (narrow)
          const Column(children: [...account, ...device])
        else
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: account)),
              SizedBox(width: WebSpacing.gap),
              Expanded(child: Column(children: device)),
            ],
          ),
      ],
    );
  }
}

class _NameCard extends ConsumerStatefulWidget {
  const _NameCard();

  @override
  ConsumerState<_NameCard> createState() => _NameCardState();
}

class _NameCardState extends ConsumerState<_NameCard> {
  late final TextEditingController _name = TextEditingController(
    text: ref.read(profileProvider)?.displayName ?? '',
  );
  bool _saved = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(profileProvider.notifier).setDisplayName(_name.text);
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    // Signing out or a first download replaces the stored name.
    ref.listen(profileProvider.select((p) => p?.displayName ?? ''), (_, name) {
      if (name != _name.text.trim()) _name.text = name;
    });
    return WebSettingsCard(
      title: WebAccount.nameTitle,
      children: [
        WebField(
          controller: _name,
          label: WebAccount.nameField,
          help: WebAccount.nameHelp,
          maxLength: 30,
          onSubmitted: _save,
        ),
        WebStatus(_saved ? WebAccount.nameSaved : null, isError: false),
        const SizedBox(height: 8),
        WebButton(label: WebAccount.saveName, kind: WebButtonKind.outline, onPressed: _save),
      ],
    );
  }
}

/// The minutes a day of the goal line in Sổ theo dõi (FR-086).
class _MinutesCard extends ConsumerStatefulWidget {
  const _MinutesCard();

  @override
  ConsumerState<_MinutesCard> createState() => _MinutesCardState();
}

class _MinutesCardState extends ConsumerState<_MinutesCard> {
  late final TextEditingController _minutes = TextEditingController(
    text: '${ref.read(dailyMinutesProvider) ?? defaultDailyMinutes}',
  );
  String? _status;
  bool _isError = false;

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final minutes = parseDailyMinutes(_minutes.text);
    if (minutes != null) await ref.read(dailyMinutesProvider.notifier).save(minutes);
    if (!mounted) return;
    setState(() {
      _isError = minutes == null;
      _status = _isError ? WebAccount.minutesInvalid : WebAccount.minutesSaved;
    });
  }

  @override
  Widget build(BuildContext context) {
    // A sync or a sign-out replaces the stored goal.
    ref.listen(dailyMinutesProvider, (_, next) {
      final text = '${next ?? defaultDailyMinutes}';
      if (text != _minutes.text.trim()) _minutes.text = text;
    });
    return WebSettingsCard(
      title: WebAccount.minutesTitle,
      children: [
        WebField(
          controller: _minutes,
          label: WebAccount.minutesField,
          help: WebAccount.minutesHelp,
          keyboardType: TextInputType.number,
          maxLength: 4,
          onSubmitted: _save,
        ),
        WebStatus(_status, isError: _isError),
        const SizedBox(height: 8),
        WebButton(label: WebAccount.saveMinutes, kind: WebButtonKind.outline, onPressed: _save),
      ],
    );
  }
}

/// The first run again, or the rest of it (FR-076).
class _SetupCard extends ConsumerWidget {
  const _SetupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final reasons = ref.watch(profileProvider)?.motivationTypes ?? const [];
    final done = ref.read(profileRepositoryProvider).isOnboardingDone;
    return WebSettingsCard(
      title: WebOnboardingStrings.settingsTitle,
      children: [
        Text(
          done ? WebOnboardingStrings.settingsDone : WebOnboardingStrings.settingsResume,
          style: WebType.body(15, color: p.ink2),
        ),
        if (reasons.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            WebOnboardingStrings.settingsReasons(reasons.map((r) => r.label).join(', ')),
            style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
          ),
        ],
        const SizedBox(height: 12),
        WebButton(
          label: done ? WebOnboardingStrings.redoSetup : WebOnboardingStrings.continueSetup,
          kind: WebButtonKind.outline,
          onPressed: () async {
            // Opening it from here brings the reminder of Trang chủ back.
            await WebOnboardingRepository().showCard();
            if (context.mounted) context.go(WebRoutes.welcome);
          },
        ),
      ],
    );
  }
}

class _LookCard extends ConsumerWidget {
  const _LookCard();

  static const List<ThemeMode> _modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final mode = ref.watch(webThemeModeProvider);
    final prefs = ref.watch(webPrefsProvider);
    return WebSettingsCard(
      title: WebAccount.lookTitle,
      children: [
        Text(
          WebAccount.themeLabel,
          style: WebType.body(14, weight: FontWeight.w600, color: p.ink2),
        ),
        const SizedBox(height: 8),
        WebSegmented(
          semanticLabel: WebAccount.themeLabel,
          labels: WebAccount.themes,
          selected: _modes.indexOf(mode),
          onSelect: (i) => ref.read(webThemeModeProvider.notifier).choose(_modes[i]),
        ),
        const SizedBox(height: 10),
        WebSwitchRow(
          label: WebAccount.reduceMotion,
          help: WebAccount.reduceMotionHelp,
          value: prefs.contains(WebPref.reduceMotion),
          onChanged: (on) => ref.read(webPrefsProvider.notifier).set(WebPref.reduceMotion, on),
        ),
      ],
    );
  }
}

class _AwayCard extends ConsumerStatefulWidget {
  const _AwayCard();

  @override
  ConsumerState<_AwayCard> createState() => _AwayCardState();
}

class _AwayCardState extends ConsumerState<_AwayCard> {
  Future<void> _allow() async {
    final tab = ref.read(tabPresenceProvider);
    var permission = tab.notifyPermission;
    if (permission == NotifyPermission.ask) {
      // The browser's question takes the focus from the page; that is not the student leaving.
      permission = await ref.read(webBlurHoldProvider).during(tab.requestNotifyPermission);
    }
    if (!mounted) return;
    if (permission == NotifyPermission.granted) {
      await ref.read(webPrefsProvider.notifier).set(WebPref.awayNotify, true);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final prefs = ref.watch(webPrefsProvider);
    void set(WebPref pref, bool on) => ref.read(webPrefsProvider.notifier).set(pref, on);
    final permission = ref.watch(tabPresenceProvider).notifyPermission;
    final on = prefs.contains(WebPref.awayNotify) && permission == NotifyPermission.granted;
    final status = switch (permission) {
      NotifyPermission.unsupported => WebCore.awayNotifyUnsupported,
      NotifyPermission.denied => WebCore.awayNotifyDenied,
      _ => on ? WebCore.awayNotifyIsOn : WebCore.awayNotifyIsOff,
    };
    final canChange = permission == NotifyPermission.ask || permission == NotifyPermission.granted;
    return WebSettingsCard(
      title: WebCore.awayCardTitle,
      children: [
        WebSwitchRow(
          label: WebAccount.overlay,
          help: WebAccount.overlayHelp,
          value: prefs.contains(WebPref.awayOverlay),
          onChanged: (value) => set(WebPref.awayOverlay, value),
        ),
        WebSwitchRow(
          label: WebAccount.blur,
          help: WebAccount.blurHelp,
          value: prefs.contains(WebPref.awayBlur),
          onChanged: (value) => set(WebPref.awayBlur, value),
        ),
        const SizedBox(height: 12),
        Text(WebCore.awayCardBody, style: WebType.body(15, color: p.ink2)),
        WebStatus(status, isError: false),
        if (canChange) ...[
          const SizedBox(height: 12),
          // One button that changes its words, so the keyboard stays on it.
          WebButton(
            label: on ? WebCore.awayNotifyOff : WebCore.awayNotifyAllow,
            kind: on ? WebButtonKind.outline : WebButtonKind.primary,
            onPressed: on ? () => set(WebPref.awayNotify, false) : _allow,
          ),
        ],
        const SizedBox(height: 16),
        Text(WebCore.awayPrivacy, style: WebType.body(14, color: p.ink2)),
      ],
    );
  }
}
