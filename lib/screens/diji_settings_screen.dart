// 3.5 Diji's settings (spec 032 user story 4, DijiSettings board). Notifications, their
// permission and the quiet hours exist on Android only.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/diji_settings.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/diji_providers.dart';
import '../router/app_router.dart';
import '../services/diji_config.dart';
import '../theme/app_theme.dart';
import '../widgets/diji/diji_view.dart';
import '../widgets/ui/ui.dart';

class DijiSettingsScreen extends ConsumerStatefulWidget {
  const DijiSettingsScreen({super.key});

  @override
  ConsumerState<DijiSettingsScreen> createState() => _DijiSettingsScreenState();
}

class _DijiSettingsScreenState extends ConsumerState<DijiSettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  /// Null while unknown.
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    // The permission may change in the phone's settings.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!ref.read(dijiNotificationsProvider).isSupported) return;
    final allowed = await ref.read(nativeBridgeProvider).hasNotificationPermission();
    if (mounted) setState(() => _allowed = allowed);
  }

  Future<void> _allow() async {
    await ref.read(nativeBridgeProvider).requestNotificationPermission();
    await _refresh();
  }

  Future<void> _pickQuietHours(DijiSettings settings) async {
    Future<int?> pick(String title, int minute) async {
      final time = await showTimePicker(
        context: context,
        helpText: title,
        initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      );
      return time == null ? null : time.hour * 60 + time.minute;
    }

    final start = await pick(AppStrings.dijiQuietFrom, settings.quietStart);
    if (start == null || !mounted) return;
    final end = await pick(AppStrings.dijiQuietTo, settings.quietEnd);
    if (end == null || !mounted) return;
    await ref
        .read(dijiSettingsProvider.notifier)
        .change(ref.read(dijiSettingsProvider).copyWith(quietStart: start, quietEnd: end));
  }

  /// The segment of [minute], or null when it is not one of the three (or not set).
  static int? _timeChoice(int? minute) {
    final index = DijiConfig.sendMinuteChoices.indexOf(minute ?? -1);
    return index < 0 ? null : index;
  }

  static String _clock(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(dijiSettingsProvider);
    final notifier = ref.read(dijiSettingsProvider.notifier);
    final android = ref.watch(dijiNotificationsProvider).isSupported;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    void change(DijiSettings next) => unawaited(notifier.change(next));
    const gap = SizedBox(height: AppSpacing.sm + AppSpacing.xs);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const GlassAppBar(title: Text(AppStrings.dijiTitle)),
      body: SkyBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              GlassCard(
                child: Row(
                  children: [
                    DijiView(state: settings.enabled ? DijiState.calm : DijiState.sleep),
                    const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            settings.enabled ? AppStrings.dijiOn : AppStrings.dijiOff,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(AppStrings.dijiOnHint, style: muted),
                        ],
                      ),
                    ),
                    Semantics(
                      label: AppStrings.dijiTitle,
                      child: Switch(
                        key: const ValueKey('diji-enabled'),
                        value: settings.enabled,
                        onChanged: (on) => change(settings.copyWith(enabled: on)),
                      ),
                    ),
                  ],
                ),
              ),
              gap,
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppStrings.dijiThreshold, style: theme.textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.sm),
                    if (settings.tone == DijiTone.persistent)
                      // Kiên trì has its own five times (ADR-0021).
                      Text(AppStrings.dijiPersistentThreshold, style: muted)
                    else
                      PillSegments<int>(
                        options: [
                          for (final minutes in DijiConfig.thresholdChoices)
                            (minutes, AppStrings.dijiMinutes(minutes)),
                        ],
                        selected: settings.thresholdMinutes,
                        onSelected: (minutes) =>
                            change(settings.copyWith(thresholdMinutes: minutes)),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    Text(AppStrings.dijiTone, style: theme.textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.sm),
                    PillSegments<DijiTone>(
                      options: const [
                        (DijiTone.gentle, AppStrings.dijiToneGentle),
                        (DijiTone.direct, AppStrings.dijiToneDirect),
                        (DijiTone.persistent, AppStrings.dijiTonePersistent),
                      ],
                      selected: settings.tone,
                      onSelected: (tone) => change(
                        settings.copyWith(tone: tone, clearToneRevert: tone == DijiTone.persistent),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      switch (settings.tone) {
                        DijiTone.gentle => AppStrings.dijiToneGentleNote,
                        DijiTone.direct => AppStrings.dijiToneDirectNote,
                        DijiTone.persistent => AppStrings.dijiTonePersistentNote,
                      },
                      key: const ValueKey('diji-tone-note'),
                      style: muted,
                    ),
                  ],
                ),
              ),
              gap,
              GlassCard(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const ValueKey('diji-clips'),
                      secondary: const Icon(AppIcons.clip),
                      title: const Text(AppStrings.dijiClipToggle),
                      subtitle: const Text(AppStrings.dijiClipToggleHint),
                      value: settings.suggestClip,
                      onChanged: (on) => change(settings.copyWith(suggestClip: on)),
                    ),
                    if (android)
                      SwitchListTile(
                        key: const ValueKey('diji-daily'),
                        secondary: const Icon(AppIcons.alarm),
                        title: const Text(AppStrings.dijiDailyToggle),
                        subtitle: const Text(AppStrings.dijiDailyNote),
                        value: settings.dailyStart,
                        onChanged: (on) {
                          change(settings.copyWith(dailyStart: on));
                          if (on && _allowed == false) unawaited(_allow());
                        },
                      ),
                    if (android && settings.dailyStart)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(AppStrings.dijiDailyTime, style: theme.textTheme.labelLarge),
                            const SizedBox(height: AppSpacing.sm),
                            PillSegments<int>(
                              options: const [
                                (0, AppStrings.dijiDailyMorning),
                                (1, AppStrings.dijiDailyAfternoon),
                                (2, AppStrings.dijiDailyEvening),
                              ],
                              selected: _timeChoice(settings.sendMinute),
                              onSelected: (index) => change(
                                settings.copyWith(sendMinute: DijiConfig.sendMinuteChoices[index]),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              settings.sendMinute == null
                                  ? AppStrings.dijiDailyAsk
                                  : AppStrings.dijiDailyAt(_clock(settings.sendMinute!)),
                              key: const ValueKey('diji-daily-time-note'),
                              style: muted,
                            ),
                          ],
                        ),
                      ),
                    if (android)
                      ListTile(
                        key: const ValueKey('diji-preview'),
                        leading: const Icon(AppIcons.play),
                        title: const Text(AppStrings.dijiPreviewRow),
                        subtitle: const Text(AppStrings.dijiPreviewRowHint),
                        trailing: const Icon(AppIcons.next),
                        onTap: () => context.push(AppRoutes.dijiPreview),
                      ),
                    if (android)
                      SwitchListTile(
                        key: const ValueKey('diji-plan'),
                        secondary: const Icon(AppIcons.calendar),
                        title: const Text(AppStrings.planReminderToggle),
                        subtitle: const Text(AppStrings.planReminderToggleHint),
                        value: settings.planReminders,
                        onChanged: (on) => change(settings.copyWith(planReminders: on)),
                      ),
                    // A fact, not a choice: nudges about distraction come only in a session.
                    const ListTile(
                      leading: Icon(AppIcons.threshold),
                      title: Text(AppStrings.dijiOnlyInSession),
                      subtitle: Text(AppStrings.dijiOnlyInSessionHint),
                    ),
                    if (android)
                      ListTile(
                        key: const ValueKey('diji-quiet'),
                        leading: const Icon(AppIcons.quietHours),
                        title: const Text(AppStrings.dijiQuiet),
                        subtitle: Text(
                          settings.quietStart == settings.quietEnd
                              ? AppStrings.dijiQuietNone
                              : '${_clock(settings.quietStart)} – ${_clock(settings.quietEnd)}',
                        ),
                        trailing: const Icon(AppIcons.next),
                        onTap: () => _pickQuietHours(settings),
                      ),
                  ],
                ),
              ),
              gap,
              // The privacy sentence comes before any permission is asked (spec 032).
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(AppIcons.permissions),
                        const SizedBox(width: AppSpacing.sm),
                        Text(AppStrings.dijiPrivacyTitle, style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(AppStrings.dijiPrivacy, style: theme.textTheme.bodyMedium),
                    if (android && _allowed != null) ...[
                      const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                      if (_allowed!)
                        Row(
                          children: [
                            Icon(AppIcons.check, color: theme.colorScheme.secondary),
                            const SizedBox(width: AppSpacing.sm),
                            Text(AppStrings.dijiAllowed, style: theme.textTheme.titleSmall),
                          ],
                        )
                      else ...[
                        Text(AppStrings.dijiDenied, style: muted),
                        const SizedBox(height: AppSpacing.sm),
                        GradientPillButton(
                          label: AppStrings.dijiAllowNotifications,
                          height: AppButton.compact,
                          onPressed: _allow,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              if (android) ...[
                gap,
                Text(
                  settings.tone == DijiTone.persistent
                      ? AppStrings.dijiTonePersistentNote
                      : AppStrings.dijiFooter,
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
