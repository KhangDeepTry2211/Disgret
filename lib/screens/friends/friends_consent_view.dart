// 6.4 Trước khi bật Bạn bè (spec 034 US1, FR-002): who sees what, how long it is kept, how to
// delete it, the 13-or-older confirmation, and the share name and username. Nothing is sent before
// the student agrees; answering "under 13" saves nothing.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../router/app_router.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/account_fields.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/ui/ui.dart';

class FriendsConsentView extends ConsumerStatefulWidget {
  const FriendsConsentView({super.key});

  @override
  ConsumerState<FriendsConsentView> createState() => _FriendsConsentViewState();
}

class _FriendsConsentViewState extends ConsumerState<FriendsConsentView> {
  final _shareName = TextEditingController();
  final _username = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _under = false;

  @override
  void dispose() {
    _shareName.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    if (_busy || service == null || me == null) return;
    final actions = ref.read(friendsActionsProvider);
    final look = ref.read(myLookProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final result = await service.join(
        uid: me,
        shareName: _shareName.text,
        username: _username.text,
        mascot: look.mascot,
        style: look.style,
        worn: look.worn,
      );
      error = switch (result) {
        JoinResult.ok => null,
        JoinResult.badName => AppStrings.consentBadName,
        JoinResult.badUsername => AppStrings.consentBadUsername,
        JoinResult.usernameTaken => AppStrings.consentTaken,
      };
      if (result == JoinResult.ok) {
        actions.reload();
        return;
      }
    } on Exception {
      error = AppStrings.friendsFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
    );

    if (_under) {
      return ListView(
        padding: padding,
        children: [
          Text(AppStrings.friendsTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.md),
          GlassCard(child: Text(AppStrings.consentUnderMessage, style: theme.textTheme.bodyLarge)),
          const SizedBox(height: AppSpacing.md),
          GradientPillButton(
            label: AppStrings.backToToday,
            height: AppButton.compact,
            onPressed: () {
              setState(() => _under = false);
              context.go(AppRoutes.today);
            },
          ),
        ],
      );
    }

    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(body, style: theme.textTheme.bodyMedium),
        ],
      ),
    );

    return ListView(
      key: const ValueKey('friends-consent'),
      padding: padding,
      children: [
        Text(AppStrings.consentTitle, style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              section(AppStrings.consentWhoTitle, AppStrings.consentWho),
              section(AppStrings.consentKeepTitle, AppStrings.consentKeep),
              section(AppStrings.consentDeleteTitle, AppStrings.consentDelete),
              section(AppStrings.privacyLeavesTitle, AppStrings.consentData),
              const FriendsHint(AppStrings.consentParent),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const ValueKey('friends-share-name'),
          controller: _shareName,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: AppStrings.consentShareName,
            helperText: AppStrings.consentShareNameHint,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const ValueKey('friends-username'),
          controller: _username,
          maxLength: 20,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: AppStrings.consentUsername,
            helperText: AppStrings.consentUsernameHint,
            helperMaxLines: 2,
          ),
        ),
        FormErrorText(_error),
        const SizedBox(height: AppSpacing.sm),
        const FriendsHint(AppStrings.consentConfirm),
        const SizedBox(height: AppSpacing.sm),
        GradientPillButton(
          label: AppStrings.consentAccept,
          height: AppButton.compact,
          onPressed: _busy ? null : _join,
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassPillButton(
          label: AppStrings.consentUnder,
          onPressed: _busy ? null : () => setState(() => _under = true),
        ),
      ],
    );
  }
}
