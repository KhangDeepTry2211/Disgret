// 5.1 Starts the web app (spec 038): the page is shown first, then accounts are connected.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'account/web_accounts_phase.dart';
import 'web_app.dart';

void runWebApp() {
  final container = ProviderContainer();
  runApp(UncontrolledProviderScope(container: container, child: const DisGretWebApp()));
  unawaited(container.read(webAccountsPhaseProvider.notifier).connect());
}
