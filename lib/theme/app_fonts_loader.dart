// 5.2 The phone theme's font (spec 026), loaded from the app bundle at start-up. It is not declared
// under `fonts:` in pubspec.yaml so that the web build neither bundles nor downloads it (spec 038).
import 'package:flutter/services.dart';

import 'app_theme.dart';

const String phoneFontAsset = 'assets/fonts/Nunito-Variable.ttf';

Future<void> loadPhoneFonts() =>
    (FontLoader(AppFonts.heading)..addFont(rootBundle.load(phoneFontAsset))).load();
