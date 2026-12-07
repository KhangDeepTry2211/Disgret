// 5.1 Điểm khởi động: mở Hive (6.2) rồi chạy giao diện.
import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/hive_boxes.dart';
import 'services/accounts_start.dart';
import 'theme/app_fonts_loader.dart';
import 'web/web_entry.dart';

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

  // 5.1 Spec 038: a browser gets the web app (own theme, router and shell); Android keeps its own.
  if (kIsWeb) {
    runWebApp();
    return;
  }
  // 5.2 Before the first frame, so no text is drawn in a stand-in font.
  await loadPhoneFonts();
  // 6.3 Optional accounts (spec 016, ADR-0013): only when this build carries the Firebase settings.
  await startAccounts();
  runApp(const ProviderScope(child: DisGretApp()));
}
