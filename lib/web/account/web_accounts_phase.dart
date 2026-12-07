// 6.3 Where the optional accounts of this web build stand (spec 038 FR-030). Studying never waits
// for this: until it is ready, and when it fails, everything stays in the browser.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/web_account_strings.dart';
import '../../providers/account_providers.dart';
import '../../services/accounts_config.dart';
import '../../services/accounts_start.dart';

enum WebAccountsPhase { notConfigured, starting, ready, failed }

/// What to say while accounts are not ready.
String webAccountsPhaseText(WebAccountsPhase phase) => switch (phase) {
  WebAccountsPhase.starting => WebAccount.starting,
  WebAccountsPhase.failed => WebAccount.failed,
  _ => WebAccount.notConfigured,
};

class WebAccountsPhaseNotifier extends Notifier<WebAccountsPhase> {
  @override
  WebAccountsPhase build() {
    if (ref.watch(accountsAvailableProvider)) return WebAccountsPhase.ready;
    return AccountsConfig.isConfigured ? WebAccountsPhase.starting : WebAccountsPhase.notConfigured;
  }

  /// Also the retry after a failure.
  Future<void> connect() async {
    if (!AccountsConfig.isConfigured || state == WebAccountsPhase.ready) return;
    state = WebAccountsPhase.starting;
    final ok = await startAccounts();
    if (!ref.mounted) return;
    if (ok) {
      // Everything built on "accounts are available" is read again.
      ref.invalidate(accountsAvailableProvider);
    } else {
      state = WebAccountsPhase.failed;
    }
  }
}

final webAccountsPhaseProvider = NotifierProvider<WebAccountsPhaseNotifier, WebAccountsPhase>(
  WebAccountsPhaseNotifier.new,
);
