# Quickstart: checking Friends

## Without a real account

```bash
flutter test                         # pure rules, image preparation, flows with a fake store
cd test/firestore_rules && npm install && npm test     # rules, in the Firebase emulator
```

`npm test` needs Java 21+ (on Windows: set `JAVA_HOME` to Android Studio's `jbr` folder). It uses
the project id `demo-disgret` and touches no real project.

## With two accounts (project lead supplies them)

1. `firebase.env.json` in the repository root (git-ignored).
2. The lead deploys: `firebase deploy --only firestore:rules,firestore:indexes`.
3. Emulator: `-gpu host -memory 2048 -feature -HardwareDecoder`; back up app data first.
4. `flutter run --dart-define-from-file=firebase.env.json`.
5. A: sign up, join Bạn bè, copy the invite code. B: same, add A. A accepts.
6. A: finish a Focus session of 5 minutes or more, post a photo to B.
7. B: sees it, reacts. A: sees who reacted.
8. A: achieve a milestone and ask B to confirm; B confirms; A's pearls show 30.
9. B: report the photo (gone for B), block A (both stop seeing each other); unblock.
10. Delete a test account and check in the console that its shared data is gone.

Restore any demo mode or emulator clock change afterwards.
