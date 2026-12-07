// 6.3 The account and share-profile cards of the settings page (spec 038 T036, T070): sign-in
// state, sync status, sign-out, deletion (ADR-0013) and the ADR-0019 profile.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../data/sync_merge.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../providers/account_providers.dart';
import '../../providers/focus_session_provider.dart';
import '../../providers/friends_providers.dart';
import '../../services/auth_service.dart';
import '../../theme/web_theme.dart';
import '../data/web_dates.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_sheet.dart';
import 'web_accounts_phase.dart';
import 'web_profile_form.dart';

/// A sheet with its title, as all settings cards are.
class WebSettingsCard extends StatelessWidget {
  const WebSettingsCard({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: WebSpacing.gap),
      child: WebSheet(
        semanticLabel: title,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text(title, style: WebType.display(24, color: p.ink)),
              ),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class WebAccountCard extends ConsumerWidget {
  const WebAccountCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final phase = ref.watch(webAccountsPhaseProvider);
    final account = ref.watch(accountStateProvider);
    final notice = ref.watch(accountNoticeProvider);
    final soft = WebType.body(15, color: p.ink2);

    final List<Widget> children;
    if (phase != WebAccountsPhase.ready) {
      children = [
        Text(webAccountsPhaseText(phase), style: soft),
        if (phase == WebAccountsPhase.failed) ...[
          const SizedBox(height: 14),
          WebButton(
            label: WebAccount.retry,
            kind: WebButtonKind.outline,
            onPressed: () => ref.read(webAccountsPhaseProvider.notifier).connect(),
          ),
        ],
      ];
    } else if (account.isSignedIn) {
      children = [const _SignedIn()];
    } else {
      final again = account.kind == AccountKind.signInAgain;
      children = [
        Text(again ? AppStrings.accountSignInAgain : WebAccount.guestIntro, style: soft),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            WebButton(
              label: AppStrings.accountSignIn,
              onPressed: () => context.go(WebRoutes.signIn),
            ),
            if (!again)
              WebButton(
                label: AppStrings.accountSignUp,
                kind: WebButtonKind.outline,
                onPressed: () => context.go(WebRoutes.signUp),
              ),
          ],
        ),
      ];
    }
    return WebSettingsCard(
      title: AppStrings.accountTitle,
      children: [...children, WebStatus(notice, isError: false)],
    );
  }
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn();

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(accountActionsProvider);
    final pending = await actions.prepareSignOut();
    if (!context.mounted) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmDialog(
        title: WebAccount.signOutTitle,
        body: pending > 0 ? WebAccount.signOutLosing(pending) : WebAccount.signOutBody,
        confirm: AppStrings.accountSignOut,
      ),
    );
    if (sure == true) await actions.signOut();
  }

  Future<void> _delete(BuildContext context) =>
      showDialog<void>(context: context, builder: (context) => const _DeleteDialog());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final email = ref.watch(accountStateProvider.select((a) => a.email));
    final status = ref.watch(syncStatusProvider);
    final studying = ref.watch(focusSessionProvider.select((s) => s.isRunning));
    final last = status.lastOkAt;
    final line = switch (status.kind) {
      SyncKind.syncing => AppStrings.accountSyncing,
      SyncKind.signInAgain => AppStrings.accountSignInAgain,
      SyncKind.synced when last != null => AppStrings.accountSyncedAt(WebDates.time(last)),
      _ => AppStrings.accountNotSynced,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebAccount.signedInAs(email), style: WebType.body(15, color: p.ink)),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(line, style: WebType.body(14, color: p.ink2)),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            WebButton(
              label: AppStrings.accountSyncNow,
              kind: WebButtonKind.outline,
              onPressed: () => ref.read(accountActionsProvider).syncNow(),
            ),
            WebButton(
              label: AppStrings.accountSignOut,
              kind: WebButtonKind.outline,
              onPressed: studying ? null : () => _signOut(context, ref),
            ),
            WebButton(
              label: AppStrings.accountDelete,
              kind: WebButtonKind.link,
              onPressed: studying ? null : () => _delete(context),
            ),
          ],
        ),
        if (studying) ...[
          const SizedBox(height: 8),
          Text(AppStrings.accountSignOutDuringSession, style: WebType.body(13, color: p.ink2)),
        ],
      ],
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({required this.title, required this.body, required this.confirm});

  final String title;
  final String body;
  final String confirm;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      title: Text(title, style: WebType.display(22, color: p.ink)),
      content: SizedBox(
        width: 400,
        child: Text(body, style: WebType.body(15, color: p.ink2)),
      ),
      actions: [
        WebButton(
          label: WebAccount.cancel,
          kind: WebButtonKind.outline,
          onPressed: () => Navigator.pop(context, false),
        ),
        WebButton(label: confirm, onPressed: () => Navigator.pop(context, true)),
      ],
    );
  }
}

class _DeleteDialog extends ConsumerStatefulWidget {
  const _DeleteDialog();

  @override
  ConsumerState<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends ConsumerState<_DeleteDialog> {
  final TextEditingController _password = TextEditingController();
  bool _clearLocal = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Read before the account goes: the card that opened this dialog is rebuilt then.
    final actions = ref.read(accountActionsProvider);
    final notice = ref.read(accountNoticeProvider.notifier);
    final navigator = Navigator.of(context);
    try {
      await actions.deleteAccount(_password.text, clearLocal: _clearLocal);
      notice.show(AppStrings.accountDeleted);
      navigator.pop();
    } on AuthFailure catch (failure) {
      _fail(
        failure.code == 'network-request-failed'
            ? AppStrings.accountDeleteNeedsNetwork
            : authErrorMessage(failure.code),
      );
    } on Object {
      _fail(AppStrings.accountDeleteNeedsNetwork);
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      title: Text(WebAccount.deleteTitle, style: WebType.display(22, color: p.ink)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.deleteMessage, style: WebType.body(15, color: p.ink2)),
              const SizedBox(height: 14),
              WebField(
                controller: _password,
                password: true,
                autofocus: true,
                label: WebAccount.deletePassword,
                onSubmitted: _delete,
              ),
              const SizedBox(height: 8),
              WebSwitchRow(
                label: WebAccount.deleteLocal,
                value: _clearLocal,
                onChanged: (value) => setState(() => _clearLocal = value),
              ),
              WebStatus(_error),
            ],
          ),
        ),
      ),
      actions: [
        WebButton(
          label: WebAccount.cancel,
          kind: WebButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
        WebButton(label: WebAccount.deleteConfirm, onPressed: _busy ? null : _delete),
      ],
    );
  }
}

/// The share profile of a signed-in student.
class WebProfileCard extends ConsumerStatefulWidget {
  const WebProfileCard({super.key});

  @override
  ConsumerState<WebProfileCard> createState() => _WebProfileCardState();
}

class _WebProfileCardState extends ConsumerState<WebProfileCard> {
  bool _creating = false;

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(accountStateProvider).isSignedIn) return const SizedBox.shrink();
    final p = WebPalette.of(context);
    final soft = WebType.body(15, color: p.ink2);
    final account = ref.watch(friendAccountProvider);
    return WebSettingsCard(
      title: WebAccount.profileTitle,
      children: account.when(
        skipLoadingOnReload: true,
        loading: () => [Text(WebAccount.profileLoading, style: soft)],
        error: (_, _) => [
          Text(WebAccount.profileFailed, style: soft),
          const SizedBox(height: 12),
          WebButton(
            label: WebAccount.retry,
            kind: WebButtonKind.outline,
            onPressed: () => ref.invalidate(friendAccountProvider),
          ),
        ],
        data: (joined) {
          if (joined != null) {
            return [_Profile(key: ValueKey(joined.profile.uid), profile: joined.profile)];
          }
          if (_creating) {
            return [
              WebProfileForm(
                onDone: () => setState(() => _creating = false),
                onCancel: () => setState(() => _creating = false),
              ),
            ];
          }
          return [
            Text(WebAccount.profileIntro, style: soft),
            const SizedBox(height: 14),
            WebButton(
              label: WebAccount.profileCreate,
              kind: WebButtonKind.outline,
              onPressed: () => setState(() => _creating = true),
            ),
          ];
        },
      ),
    );
  }
}

class _Profile extends ConsumerStatefulWidget {
  const _Profile({required this.profile, super.key});

  final ShareProfile profile;

  @override
  ConsumerState<_Profile> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<_Profile> {
  late final TextEditingController _name = TextEditingController(text: widget.profile.shareName);
  String? _message;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final service = ref.read(friendsServiceProvider);
    if (service == null) return;
    String message;
    var failed = true;
    try {
      if (await service.rename(widget.profile, _name.text)) {
        message = WebAccount.profileSaved;
        failed = false;
        ref.invalidate(friendAccountProvider);
      } else {
        message = AppStrings.consentBadName;
      }
    } on Exception {
      message = WebAccount.profileSaveFailed;
    }
    if (mounted) {
      setState(() {
        _message = message;
        _failed = failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebAccount.handle(widget.profile.username), style: WebType.body(15, color: p.ink)),
        Text(
          WebAccount.inviteCode(widget.profile.inviteCode),
          style: WebType.body(14, color: p.ink2),
        ),
        const SizedBox(height: 12),
        WebField(
          controller: _name,
          label: AppStrings.consentShareName,
          help: AppStrings.consentShareNameHint,
          maxLength: 30,
          onSubmitted: _save,
        ),
        WebStatus(_message, isError: _failed),
        const SizedBox(height: 8),
        WebButton(label: WebAccount.saveName, kind: WebButtonKind.outline, onPressed: _save),
      ],
    );
  }
}
