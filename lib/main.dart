// 5.1 Điểm khởi động: mở Hive (6.2) rồi chạy giao diện.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry, debugPrint, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/hive_boxes.dart';
import 'services/accounts_config.dart';
import 'services/firestore_remote_store.dart';
import 'web/web_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 5.2 The Nunito font is bundled in assets/fonts/ (spec 026): nothing is fetched over
  // the network, so the text looks right without wifi too.
  GoogleFonts.config.allowRuntimeFetching = false;
  // Its OFL licence appears in the app's licence page.
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Nunito', 'Nunito-OFL.txt'),
      ('Bricolage Grotesque', 'BricolageGrotesque-OFL.txt'),
      ('Be Vietnam Pro', 'BeVietnamPro-OFL.txt'),
    ]) {
      final license = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([name], license);
    }
  });

  await Hive.initFlutter();
  await HiveBoxes.openAll();

  // 6.3 Optional accounts (spec 016, ADR-0013): only when this build carries the Firebase settings.
  // If Firebase cannot start, the app runs as before with accounts hidden.
  if (AccountsConfig.isConfigured) {
    try {
      await Firebase.initializeApp(options: AccountsConfig.options);
      FirestoreRemoteStore.configure();
      AccountsConfig.ready = true;
    } on Object catch (error) {
      debugPrint('Accounts unavailable: Firebase did not start ($error)');
    }
  }

  // 5.1 Spec 038: a browser gets the web app (own theme, router and shell); Android keeps its own.
  runApp(ProviderScope(child: kIsWeb ? const DisGretWebApp() : const DisGretApp()));
}
