// 6.3 Tài khoản (spec 016, research.md R2): Firebase settings come from
// `flutter run --dart-define-from-file=firebase.env.json` (git-ignored, supplied by the project
// lead). Without them every account entry point is hidden (FR-003) and nothing goes online.
// The web (spec 038) has its own web-app values, or in development the emulators on this computer.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class AccountsConfig {
  AccountsConfig._();

  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');

  static const String _webApiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  static const String _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const String _webAuthDomain = String.fromEnvironment('FIREBASE_WEB_AUTH_DOMAIN');

  static const bool _emulatorAsked = bool.fromEnvironment('FIREBASE_EMULATOR');

  /// Web development only (`flutter run` with --dart-define=FIREBASE_EMULATOR=true): the Auth and
  /// Firestore emulators on this computer, with a demo project that exists nowhere. Debug builds
  /// only: after a reload the Auth plugin re-attaches to the emulator before restoring the sign-in
  /// only there; a profile build would go on to the real servers without saying so.
  static bool get useEmulator => kIsWeb && kDebugMode && _emulatorAsked;

  static const String emulatorHost = '127.0.0.1';
  static const int authEmulatorPort = 9099;
  static const int firestoreEmulatorPort = 8089;

  /// True when this build carries the values its platform needs.
  static bool get isConfigured {
    if (useEmulator) return true;
    const web = [_webApiKey, _webAppId, _projectId, _senderId];
    const android = [_apiKey, _appId, _projectId, _senderId];
    return (kIsWeb ? web : android).every((value) => value.isNotEmpty);
  }

  static FirebaseOptions get options {
    if (useEmulator) {
      return const FirebaseOptions(
        apiKey: 'demo-key',
        appId: '1:000000000000:web:demo',
        messagingSenderId: '000000000000',
        projectId: 'demo-disgret',
      );
    }
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: _webApiKey,
        appId: _webAppId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        authDomain: _webAuthDomain,
      );
    }
    return const FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _senderId,
      projectId: _projectId,
    );
  }

  /// Set once Firebase started; accounts are offered only then.
  static bool ready = false;
}
