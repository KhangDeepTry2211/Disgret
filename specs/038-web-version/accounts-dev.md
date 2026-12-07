# Accounts on the web: configuration and local testing (spec 038)

## Try it on this computer (no cloud project)

```bash
# terminal 1: Auth and Firestore emulators with the repository's rules. Needs Java 21 or newer
# (Android Studio ships one: "C:\Program Files\Android\Android Studio\jbr\bin" on PATH).
firebase emulators:start --only auth,firestore --project demo-disgret
# terminal 2
flutter run -d chrome --dart-define=FIREBASE_EMULATOR=true
```

- `demo-disgret` is a Firebase demo project: it exists nowhere and nothing is deployed.
- Emulator mode works in **debug builds only**. In a profile build the Auth plugin attaches to the
  emulator too late after a page reload and then talks to Google's servers without saying so (seen
  on 2026-12-07 with a made-up test account), so the code refuses it there.
- The first load of a debug build takes about 15 seconds to connect (the Firebase scripts).
- The red "Running in emulator mode" strip at the bottom is added by the Firebase SDK.

## A real build

The web app needs its **own** Firebase web app; only the project lead decides to create one (agents
never create cloud projects or apps without that). `disgret-qs8m` already has one, named
"focus_app (web)": `firebase apps:list WEB`, then `firebase apps:sdkconfig WEB <appId>` prints the
values. Add to the git-ignored `firebase.env.json`:

| Key | From the console, web app settings |
|---|---|
| `FIREBASE_WEB_API_KEY` | `apiKey` |
| `FIREBASE_WEB_APP_ID` | `appId` |
| `FIREBASE_WEB_AUTH_DOMAIN` | `authDomain` |

`FIREBASE_PROJECT_ID` and `FIREBASE_MESSAGING_SENDER_ID` are shared with Android. Without the web
keys the settings page says accounts are not turned on and everything stays in the browser.

In the console, Authentication must allow the site's domain. Friends and groups need the rules and
indexes of this branch (`firestore.rules`, `firestore.indexes.json`) deployed to the project.

Build and try it on this computer (use `localhost`, not `127.0.0.1`, which is not an authorised
domain):

```bash
flutter build web --release --no-web-resources-cdn --dart-define-from-file=firebase.env.json
# then serve build/web with any static server and open http://localhost:<port>
```

Constitution 3.2.0 covers the web as a target that sends data. The rules and indexes of this branch
were deployed to `disgret-qs8m` on 2026-12-08 (lead's approval); nothing else is deployed. The steps
before going live are listed in `pr.md`.
