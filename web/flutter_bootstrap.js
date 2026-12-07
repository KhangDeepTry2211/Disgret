// 5.1 Spec 038: Flutter's default start-up also registers its deprecated service worker, which
// unregisters itself. On a slow link that left about one first visit in ten stuck on the loading
// line (a cancelled request for FontManifest.json), so the app is loaded without it.
{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load();
