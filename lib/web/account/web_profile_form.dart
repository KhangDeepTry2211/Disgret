// 6.4 The share profile of the web (spec 038 FR-031): the same record as on the phone
// (`shareProfiles/{uid}`, ADR-0019): share name, username and the Gret outfit, made only after the
// student reads who sees it and confirms being 13 or older. "Under 13" saves nothing.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../providers/friends_providers.dart';
import '../../services/friends_service.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';

class WebProfileForm extends ConsumerStatefulWidget {
  const WebProfileForm({required this.onDone, required this.onCancel, super.key});

  /// The profile exists.
  final VoidCallback onDone;

  /// "Để sau", or the student is under 13.
  final VoidCallback onCancel;

  @override
  ConsumerState<WebProfileForm> createState() => _WebProfileFormState();
}

class _WebProfileFormState extends ConsumerState<WebProfileForm> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _username = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _under = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    if (_busy || service == null || me == null) return;
    final look = ref.read(myLookProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final result = await service.join(
        uid: me,
        shareName: _name.text,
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
        ref.invalidate(friendAccountProvider);
        if (mounted) widget.onDone();
        return;
      }
    } on Exception {
      error = WebAccount.profileSaveFailed;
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
    final p = WebPalette.of(context);
    Widget text(String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        value,
        style: WebType.body(14, weight: strong ? FontWeight.w700 : FontWeight.w400, color: p.ink2),
      ),
    );
    if (_under) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WebStatus(WebAccount.underProfile, isError: false),
          const SizedBox(height: 14),
          WebButton(label: WebAccount.cancel, onPressed: widget.onCancel),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        text(AppStrings.consentWhoTitle, strong: true),
        text(AppStrings.consentWho),
        text(AppStrings.consentData),
        text(AppStrings.consentDelete),
        text(WebAccount.parent, strong: true),
        const SizedBox(height: 8),
        WebField(
          controller: _name,
          autofocus: true,
          label: AppStrings.consentShareName,
          help: AppStrings.consentShareNameHint,
          maxLength: 30,
          onSubmitted: _join,
        ),
        const SizedBox(height: 8),
        WebField(
          controller: _username,
          label: AppStrings.consentUsername,
          help: AppStrings.consentUsernameHint,
          maxLength: 20,
          onSubmitted: _join,
        ),
        WebStatus(_error),
        const SizedBox(height: 10),
        text(WebAccount.profileConfirm),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            WebButton(label: WebAccount.profileSubmit, onPressed: _busy ? null : _join),
            WebButton(
              label: WebAccount.ageNo,
              kind: WebButtonKind.outline,
              onPressed: () => setState(() => _under = true),
            ),
            WebButton(
              label: WebAccount.profileSkip,
              kind: WebButtonKind.link,
              onPressed: widget.onCancel,
            ),
          ],
        ),
      ],
    );
  }
}
