// 6.3 Sign-up on the web (spec 038 T070): first what is stored and the 13-or-older question of
// ADR-0019 ("under 13" makes no account and saves nothing), then email and password, then the
// optional share profile.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/sync_merge.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../providers/account_providers.dart';
import '../../providers/app_providers.dart';
import '../../services/auth_service.dart';
import '../../theme/web_theme.dart';
import '../account/web_accounts_phase.dart';
import '../account/web_profile_form.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

enum _Step { notice, under, form, profile }

class WebSignUpScreen extends ConsumerStatefulWidget {
  const WebSignUpScreen({super.key});

  @override
  ConsumerState<WebSignUpScreen> createState() => _WebSignUpScreenState();
}

class _WebSignUpScreenState extends ConsumerState<WebSignUpScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  _Step _step = _Step.notice;
  String? _error;
  bool _busy = false;
  bool _emailInUse = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final problem = !looksLikeEmail(_email.text)
        ? AppStrings.accountInvalidEmail
        : _password.text.length < minPasswordLength
        ? AppStrings.accountWeakPassword
        : null;
    setState(() {
      _error = problem;
      _emailInUse = false;
      _busy = problem == null;
    });
    if (problem != null) return;
    try {
      await ref.read(accountActionsProvider).signUp(_email.text, _password.text);
      if (mounted) setState(() => _step = _Step.profile);
    } on AuthFailure catch (failure) {
      if (mounted) {
        setState(() {
          _error = authErrorMessage(failure.code);
          _emailInUse = failure.code == 'email-already-in-use';
        });
      }
    } on Object {
      if (mounted) setState(() => _error = AppStrings.accountNoNetwork);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _done() => context.go(WebRoutes.settings);

  /// The account exists: offer the first run if it was never finished (FR-075).
  void _afterSignUp() => context.go(
    ref.read(profileRepositoryProvider).isOnboardingDone ? WebRoutes.settings : WebRoutes.welcome,
  );

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final ready = ref.watch(accountsAvailableProvider);
    final phase = ref.watch(webAccountsPhaseProvider);
    final (title, body) = !ready
        ? (WebAccount.signUpTitle, <Widget>[Text(webAccountsPhaseText(phase), style: _soft(p))])
        : switch (_step) {
            _Step.notice => (AppStrings.privacyTitle, _notice(p)),
            _Step.under => (WebAccount.underTitle, _under(p)),
            _Step.form => (WebAccount.signUpTitle, _form(p)),
            _Step.profile => (
              WebAccount.profileTitle,
              [WebProfileForm(onDone: _afterSignUp, onCancel: _afterSignUp)],
            ),
          };
    return WebPage(
      title: _step == _Step.profile ? WebAccount.createdTitle : WebAccount.signUpTitle,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: WebSheet(
            semanticLabel: title,
            child: Column(
              key: ValueKey(_step),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != WebAccount.signUpTitle) ...[
                  Text(title, style: WebType.display(24, color: p.ink)),
                  const SizedBox(height: 14),
                ],
                ...body,
              ],
            ),
          ),
        ),
      ],
    );
  }

  static TextStyle _soft(WebPalette p) => WebType.body(15, color: p.ink2);

  List<Widget> _notice(WebPalette p) {
    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
          ),
          const SizedBox(height: 4),
          Text(body, style: _soft(p)),
        ],
      ),
    );
    return [
      section(AppStrings.privacyLeavesTitle, WebAccount.privacyLeaves),
      section(AppStrings.privacyFriendsTitle, AppStrings.privacyFriends),
      section(AppStrings.privacyWhereTitle, AppStrings.privacyWhere),
      section(WebAccount.privacyStaysTitle, WebAccount.privacyStays),
      Text('${AppStrings.privacyNoTracking} ${AppStrings.privacyDelete}', style: _soft(p)),
      const SizedBox(height: 14),
      Text(
        WebAccount.ageQuestion,
        style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
      ),
      const SizedBox(height: 4),
      Text(WebAccount.parent, style: _soft(p)),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 10,
        children: [
          WebButton(label: WebAccount.ageYes, onPressed: () => setState(() => _step = _Step.form)),
          WebButton(
            label: WebAccount.ageNo,
            kind: WebButtonKind.outline,
            onPressed: () => setState(() => _step = _Step.under),
          ),
          WebButton(label: AppStrings.privacyLater, kind: WebButtonKind.link, onPressed: _done),
        ],
      ),
    ];
  }

  List<Widget> _under(WebPalette p) => [
    Text(WebAccount.underBody, style: _soft(p)),
    const SizedBox(height: 16),
    WebButton(label: WebAccount.toToday, onPressed: () => context.go(WebRoutes.today)),
  ];

  List<Widget> _form(WebPalette p) => [
    Text(AppStrings.accountSignUpLead, style: _soft(p)),
    const SizedBox(height: 16),
    AutofillGroup(
      child: Column(
        children: [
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
            help: AppStrings.accountWeakPassword,
            autofillHints: const [AutofillHints.newPassword],
            onSubmitted: _submit,
          ),
        ],
      ),
    ),
    WebStatus(_error),
    const SizedBox(height: 16),
    Wrap(
      spacing: 12,
      runSpacing: 10,
      children: [
        WebButton(label: AppStrings.accountSignUp, onPressed: _busy ? null : _submit),
        WebButton(
          label: _emailInUse ? AppStrings.accountSignIn : AppStrings.accountHaveAccount,
          kind: WebButtonKind.link,
          onPressed: () => context.go(WebRoutes.signIn),
        ),
      ],
    ),
  ];
}
