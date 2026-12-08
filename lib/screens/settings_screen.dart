// 5.1 Màn Cài đặt: xem hồ sơ, lối vào Thống kê (8.2), Reset break (7.1, 2.1, 2.3)
// và quản lý dữ liệu.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daily_goal.dart';
import '../data/models/reel_labels.dart';
import '../data/models/reel_preferences.dart';
import '../data/models/user_profile.dart';
import '../l10n/app_strings.dart';
import '../providers/account_providers.dart';
import '../providers/app_providers.dart';
import '../providers/focus_session_provider.dart';
import '../providers/reel_providers.dart';
import '../providers/tour_providers.dart';
import '../router/app_router.dart';
import 'account_screen.dart';
import '../services/focus_session_timer.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/ui.dart';
import '../widgets/app_dialogs.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// Tên app hiện trên màn can thiệp khi bấm thử.
  static const String _demoAppName = 'TikTok';

  Future<void> _createDemoData(BuildContext context, WidgetRef ref) async {
    await ref.read(appDataActionsProvider).createDemoData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã tạo dữ liệu mẫu')));
  }

  Future<void> _clearAllData(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(appDataActionsProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xoá toàn bộ dữ liệu?',
      message:
          'Mục tiêu, thói quen, lịch sử ghi nhận và hồ sơ của bạn sẽ bị xoá, '
          'app quay về như mới cài. Không thể hoàn tác.',
      confirmLabel: 'Xoá hết',
    );
    if (!confirmed) return;

    // 6.3 Signed in: sign out on this phone only; the account's online data stays (spec 016).
    await ref.read(accountActionsProvider).signOutLocally();
    await actions.clearAll();
    ref.read(accountStateProvider.notifier).refresh();
    ref.invalidate(focusSessionProvider); // Phiên đang chạy (nếu có) cũng bị huỷ.
    if (!context.mounted) return;
    context.go(AppRoutes.onboarding);
  }

  /// 5.1 Edits the name in a small dialog; "Hủy" keeps it as it was.
  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: current),
    );
    if (name != null) await ref.read(profileProvider.notifier).setDisplayName(name);
  }

  /// 5.1 Edits the minutes a day of the goal line (spec 038).
  Future<void> _editMinutes(BuildContext context, WidgetRef ref, int current) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _MinutesDialog(initial: current),
    );
    if (minutes != null) await ref.read(dailyMinutesProvider.notifier).save(minutes);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider);
    final minutes = ref.watch(dailyMinutesProvider);
    final preferences = profile?.preferences ?? ReelPreferences.none;
    final native = ref.read(nativeBridgeProvider);

    // Spec 027 (Settings board): the clear glass bar with a back button, the sky backdrop, grouped
    // glass cards with icon tiles; every entry works as before.
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const GlassAppBar(title: Text('Cài đặt')),
      body: SkyBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // 6.3 Tài khoản (spec 016 FR-002, FR-017): hidden when the build has no backend.
              if (ref.watch(accountsAvailableProvider)) ...[
                const _AccountRow(),
                const SizedBox(height: AppSpacing.sm),
              ],
              // 5.1 Tên gọi (spec 007): only for the greeting on Hôm nay.
              Card(
                child: ListTile(
                  leading: const _IconTile(AppIcons.name),
                  title: const Text(AppStrings.nameLabel),
                  subtitle: Text(
                    (profile?.displayName ?? '').isEmpty
                        ? AppStrings.nameNotSet
                        : profile!.displayName,
                  ),
                  onTap: () => _editName(context, ref, profile?.displayName ?? ''),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: ListTile(
                  leading: const _IconTile(AppIcons.focus),
                  title: const Text(AppStrings.dailyMinutesLabel),
                  subtitle: Text(
                    minutes == null
                        ? AppStrings.dailyMinutesDefault(defaultDailyMinutes)
                        : AppStrings.dailyMinutesValue(minutes),
                  ),
                  onTap: () => _editMinutes(context, ref, minutes ?? defaultDailyMinutes),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Động lực của bạn',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // 1.1 Profile summary (spec 015 FR-007): reasons, liked formats and tone.
              _ProfileChips(
                label: AppStrings.profileReasons,
                values: [for (final type in profile?.motivationTypes ?? const []) type.label],
              ),
              if (preferences.formats.isNotEmpty)
                _ProfileChips(
                  label: AppStrings.profileFormats,
                  values: [for (final format in preferences.formats.take(2)) format.label],
                ),
              if (preferences.tone != VideoTone.unknown)
                _ProfileChips(label: AppStrings.profileTone, values: [preferences.tone.label]),
              // 1.1 Làm lại quiz để đổi hồ sơ động lực; phần phụ giúp app hiểu thêm.
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(AppIcons.replay),
                  label: const Text(AppStrings.quizRetake),
                  onPressed: () => context.push(AppRoutes.quiz),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const _IconTile(AppIcons.quizScenario),
                  title: const Text(AppStrings.quizExtra),
                  subtitle: const Text(AppStrings.quizExtraSubtitle),
                  trailing: const Icon(AppIcons.next),
                  onTap: () => context.push(AppRoutes.quizExtra),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Độ dài reel ưa thích: '
                '${profile?.preferredReelLength ?? UserProfile.defaultReelLength} giây',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              // 3.5 Diji (spec 032).
              Card(
                child: ListTile(
                  leading: const _IconTile(AppIcons.diji),
                  title: const Text(AppStrings.dijiTitle),
                  subtitle: const Text(AppStrings.dijiSettingsSubtitle),
                  trailing: const Icon(AppIcons.next),
                  onTap: () => context.push(AppRoutes.dijiSettings),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (native.isSupported) ...[
                Text(
                  'Reset break',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const _IconTile(AppIcons.permissions),
                        title: const Text('Quyền cho Reset break'),
                        onTap: () => context.push(AppRoutes.resetBreakPermissions),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const _IconTile(AppIcons.blocked),
                        title: const Text('Ứng dụng cần nhắc'),
                        onTap: () => context.push(AppRoutes.blockedApps),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const _IconTile(AppIcons.intervention),
                        title: const Text('Thử màn can thiệp'),
                        subtitle: const Text('Mở ngay màn nhắc để xem thử'),
                        onTap: () => native.showIntervention(_demoAppName),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              Text(
                'Dữ liệu',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: Column(
                  children: [
                    // 3.1 Chế độ demo để test và trình bày nhanh.
                    SwitchListTile(
                      secondary: const _IconTile(AppIcons.focus),
                      title: const Text('Chế độ demo'),
                      subtitle: const Text(
                        '1 phút của phiên học và giờ nghỉ chỉ dài '
                        '${FocusSessionTimer.demoSecondsPerMinute} giây',
                      ),
                      value: profile?.demoMode ?? false,
                      onChanged: (enabled) =>
                          ref.read(profileProvider.notifier).setDemoMode(enabled),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const _IconTile(AppIcons.replay),
                      title: const Text('Xem lại màn giới thiệu'),
                      onTap: () async {
                        await ref.read(profileRepositoryProvider).resetOnboarding();
                        if (!context.mounted) return;
                        context.go(AppRoutes.onboarding);
                      },
                    ),
                    const Divider(),
                    // 5.7 Replays the guided tour on Hôm nay (spec 022 FR-006).
                    ListTile(
                      leading: const _IconTile(AppIcons.replay),
                      title: const Text(AppStrings.tourReplay),
                      subtitle: const Text(AppStrings.tourReplaySubtitle),
                      onTap: () async {
                        await ref.read(guidedTourProvider.notifier).schedule();
                        if (!context.mounted) return;
                        context.go(AppRoutes.today);
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const _IconTile(AppIcons.demoData),
                      title: const Text('Tạo dữ liệu mẫu'),
                      subtitle: const Text(
                        '1 mục tiêu, 2 thói quen, lịch sử 5 ngày, phiên học và sự kiện cho Thống kê',
                      ),
                      onTap: () => _createDemoData(context, ref),
                    ),
                    // 1.2 Spec 035: the clips downloaded from the library, shown only when the build
                    // has an address for them.
                    if (cloudEnabled(ref.watch(reelsBaseUrlProvider))) ...[
                      const Divider(),
                      const _DownloadedClipsTile(),
                    ],
                    const Divider(),
                    ListTile(
                      leading: const _IconTile(AppIcons.deleteAll, danger: true),
                      iconColor: theme.colorScheme.error,
                      textColor: theme.colorScheme.error,
                      title: const Text('Xoá toàn bộ dữ liệu'),
                      onTap: () => _clearAllData(context, ref),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Clip đã tải": how much the downloaded clips take, and a way to remove them.
class _DownloadedClipsTile extends ConsumerWidget {
  const _DownloadedClipsTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(reelCacheSizeProvider).value ?? 0;

    return ListTile(
      key: const ValueKey('downloaded-clips'),
      leading: const _IconTile(AppIcons.downloaded),
      title: const Text(AppStrings.reelCacheTitle),
      subtitle: Text(AppStrings.reelCacheSize(bytes ~/ (1000 * 1000))),
      trailing: bytes == 0
          ? null
          : TextButton(
              onPressed: () async {
                final store = await ref.read(reelStoreProvider.future);
                await store?.clear();
                ref
                  ..invalidate(reelCacheSizeProvider)
                  ..invalidate(availableReelsProvider);
              },
              child: const Text(AppStrings.reelCacheClear),
            ),
    );
  }
}

/// A rounded square with a tinted fill behind a settings icon (Settings board); red for
/// destructive entries.
class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, {this.danger = false});

  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colour = danger ? scheme.error : scheme.secondary;
    return Container(
      width: AppSettings.iconTile,
      height: AppSettings.iconTile,
      decoration: BoxDecoration(
        color: danger ? scheme.error.withValues(alpha: 0.12) : AppTokens.of(context).tint,
        borderRadius: AppRadius.smallBorder,
      ),
      child: Icon(icon, size: AppButton.iconGlyph - 2, color: colour),
    );
  }
}

/// 5.1 Tên gọi (spec 007): returns the typed name on "Lưu", null on "Hủy". Owns its text controller
/// so it lives as long as the dialog, closing animation included.
/// One line of the profile summary: a small label and the values as chips.
class _ProfileChips extends StatelessWidget {
  const _ProfileChips({required this.label, required this.values});

  final String label;
  final List<String> values;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [for (final value in values) Chip(label: Text(value))],
          ),
        ],
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.nameLabel),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        maxLength: UserProfile.maxNameLength,
        decoration: const InputDecoration(
          hintText: AppStrings.nameHint,
          helperText: AppStrings.namePrivacy,
          helperMaxLines: 2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}

/// 5.1 The daily minutes goal; "Lưu" with anything but 1 to 1440 minutes stays open.
class _MinutesDialog extends StatefulWidget {
  const _MinutesDialog({required this.initial});

  final int initial;

  @override
  State<_MinutesDialog> createState() => _MinutesDialogState();
}

class _MinutesDialogState extends State<_MinutesDialog> {
  late final TextEditingController _controller = TextEditingController(text: '${widget.initial}');
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final minutes = parseDailyMinutes(_controller.text);
    if (minutes == null) {
      setState(() => _invalid = true);
    } else {
      Navigator.of(context).pop(minutes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.dailyMinutesLabel),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 4,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          helperText: AppStrings.dailyMinutesHelp,
          errorText: _invalid ? AppStrings.dailyMinutesInvalid : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(onPressed: _save, child: const Text(AppStrings.save)),
      ],
    );
  }
}

/// 6.3 "Tài khoản" with the email and sync status, or the guest note (contracts/account-ui.md).
class _AccountRow extends ConsumerWidget {
  const _AccountRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountStateProvider);
    final status = ref.watch(syncStatusProvider);
    final notice = ref.watch(accountNoticeProvider);
    final subtitle =
        notice ??
        switch (account.kind) {
          AccountKind.signedIn => syncStatusLabel(status),
          AccountKind.signInAgain => AppStrings.accountSignInAgain,
          AccountKind.guest || AccountKind.unavailable => AppStrings.accountGuestSubtitle,
        };
    void open() {
      ref.read(accountNoticeProvider.notifier).show(null);
      context.push(AppRoutes.account);
    }

    final initial = account.isSignedIn && account.email.isNotEmpty
        ? account.email[0].toUpperCase()
        : 'D';
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        leading: Container(
          width: AppButton.icon,
          height: AppButton.icon,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [AppColors.navyDeep, AppColors.navy]),
          ),
          child: Text(
            initial,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.onNavy),
          ),
        ),
        title: Text(account.isSignedIn ? account.email : AppStrings.accountTitle),
        subtitle: Text(subtitle),
        trailing: account.isSignedIn
            ? const Icon(AppIcons.next)
            : SizedBox(
                width: AppSettings.signInButton,
                child: GradientPillButton(
                  label: AppStrings.accountSignIn,
                  height: AppSettings.signInHeight,
                  onPressed: open,
                ),
              ),
        onTap: open,
      ),
    );
  }
}
