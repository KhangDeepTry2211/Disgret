// 6.3 Starts Firebase for the optional accounts. Both entry points use it: the phone before its
// first frame, the web after it (spec 038: a slow or missing network must not delay the page).
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'accounts_config.dart';
import 'firebase_auth_service.dart';
import 'firestore_remote_store.dart';

/// True when accounts can be offered. Never throws: without them the app runs as before.
Future<bool> startAccounts() async {
  if (!AccountsConfig.isConfigured) return false;
  if (AccountsConfig.ready) return true;
  try {
    await Firebase.initializeApp(options: AccountsConfig.options)
        .timeout(const Duration(seconds: 20));
    FirestoreRemoteStore.configure();
    if (AccountsConfig.useEmulator) {
      await FirebaseAuthService.useEmulator(
        AccountsConfig.emulatorHost,
        AccountsConfig.authEmulatorPort,
      );
      FirestoreRemoteStore.useEmulator(
        AccountsConfig.emulatorHost,
        AccountsConfig.firestoreEmulatorPort,
      );
    }
    AccountsConfig.ready = true;
  } on Object catch (error) {
    debugPrint('Accounts unavailable: Firebase did not start ($error)');
  }
  return AccountsConfig.ready;
}
