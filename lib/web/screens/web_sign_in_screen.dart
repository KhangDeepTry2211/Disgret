// 6.3 Sign-in on the web (spec 038 T070): the phone's email-and-password rules (spec 016), with the
// same question when both the browser and the account already hold data.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/sync_merge.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../providers/account_providers.dart';
import '../../services/auth_service.dart';
import '../../services/sync_engine.dart';
import '../../theme/web_theme.dart';
import '../account/web_accounts_phase.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

class WebSignInScreen extends ConsumerStatefulWidget {
  const WebSignInScreen({super.key});

  @override
  ConsumerState<WebSignInScreen> createState() => _WebSignInScreenState();
}

class _WebSignInScreenState extends ConsumerState<WebSignInScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String? _error;
  String? _notice;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _say({String? error, String? notice}) => setState(() {
    _error = error;
    _notice = notice;
  });

  Future<void> _submit() async {
    if (_busy) return;
    if (!looksLikeEmail(_email.text)) return _say(error: AppStrings.accountInvalidEmail);
    if (_password.text.isEmpty) return _say(error: AppStrings.accountWrongCredentials);
    _say();
    setState(() => _busy = true);
    final actions = ref.read(accountActionsProvider);
    try {
      final status = await actions.signIn(_email.text, _password.text);
      if (status == FirstLoginStatus.needsMergeChoice) {
        if (!mounted) return;
        final choice = await showDialog<MergeChoice>(
          context: context,
          builder: (context) => const _MergeDialog(),
        );
        if (choice == null) {
          await actions.cancelSignIn();
          return;
        }
        await actions.completeSignIn(choice);
      }
      if (mounted) context.go(WebRoutes.settings);
    } on AuthFailure catch (failure) {
      if (mounted) _say(error: authErrorMessage(failure.code));
    } on Object {
      if (mounted) _say(error: AppStrings.accountNoNetwork);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    if (!looksLikeEmail(_email.text)) return _say(notice: WebAccount.resetNeedsEmail);
    try {
      await ref.read(accountActionsProvider).sendPasswordReset(_email.text);
      if (mounted) _say(notice: AppStrings.accountResetSent);
    } on AuthFailure catch (failure) {
      if (mounted) _say(error: authErrorMessage(failure.code));
    } on Object {
      if (mounted) _say(error: AppStrings.accountNoNetwork);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final ready = ref.watch(accountsAvailableProvider);
    final phase = ref.watch(webAccountsPhaseProvider);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => context.go(WebRoutes.settings),
      },
      child: WebPage(
        title: WebAccount.signInTitle,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: WebSheet(
              semanticLabel: AppStrings.accountWelcomeBack,
              child: !ready
                  ? Text(webAccountsPhaseText(phase), style: WebType.body(15, color: p.ink2))
                  : AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.accountWelcomeBack,
                            style: WebType.display(24, color: p.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppStrings.accountSignInLead,
                            style: WebType.body(15, color: p.ink2),
                          ),
                          const SizedBox(height: 18),
                          WebField(
                            controller: _email,
                            autofocus: true,
                            label: AppStrings.accountEmail,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            onSubmitted: _submit,
                          ),
                          const SizedBox(height: 12),
                          WebField(
                            controller: _password,
                            password: true,
                            label: AppStrings.accountPassword,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: _submit,
                          ),
                          WebStatus(_error),
                          WebStatus(_notice, isError: false),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            children: [
                              WebButton(
                                label: AppStrings.accountSignIn,
                                onPressed: _busy ? null : _submit,
                              ),
                              WebButton(
                                label: AppStrings.accountForgotPassword,
                                kind: WebButtonKind.link,
                                onPressed: _forgot,
                              ),
                              WebButton(
                                label: AppStrings.accountNoAccountYet,
                                kind: WebButtonKind.link,
                                onPressed: () => context.go(WebRoutes.signUp),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MergeDialog extends StatelessWidget {
  const _MergeDialog();

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      title: Text(AppStrings.mergeTitle, style: WebType.display(22, color: p.ink)),
      content: SizedBox(
        width: 400,
        child: Text(AppStrings.mergeMessage, style: WebType.body(15, color: p.ink2)),
      ),
      actions: [
        WebButton(
          label: WebAccount.cancel,
          kind: WebButtonKind.link,
          onPressed: () => Navigator.pop(context),
        ),
        WebButton(
          label: AppStrings.mergeUseAccount,
          kind: WebButtonKind.outline,
          onPressed: () => Navigator.pop(context, MergeChoice.useAccount),
        ),
        WebButton(
          label: AppStrings.mergeKeepBoth,
          onPressed: () => Navigator.pop(context, MergeChoice.merge),
        ),
      ],
    );
  }
}
