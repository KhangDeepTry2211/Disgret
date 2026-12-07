// 5.1 Starts the web app (spec 038): the page is shown first, then accounts are connected.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/friends_providers.dart';
import 'account/web_accounts_phase.dart';
import 'friends/web_pictures.dart';
import 'web_app.dart';

void runWebApp() {
  final container = ProviderContainer(
    overrides: [
      // Spec 038: a moment is re-encoded by the browser, not by Dart on the page's thread.
      photoPrepProvider.overrideWith((ref) {
        final pictures = ref.watch(webPicturesProvider);
        return (bytes) async => (await pictures.prepare(bytes, PictureLimits.moment)).jpeg;
      }),
    ],
  );
  runApp(UncontrolledProviderScope(container: container, child: const DisGretWebApp()));
  unawaited(container.read(webAccountsPhaseProvider.notifier).connect());
}
