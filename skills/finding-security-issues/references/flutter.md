# Flutter checks

Read with the checklist of [SKILL.md](../SKILL.md), and go deeper with [android.md](android.md), [ios.md](ios.md) and [mobile-backend.md](mobile-backend.md). The app runs on a device the attacker owns: anything shipped in the binary, stored on the device or sent over the network can be read and changed.

Apply the web checklist to the backend the app calls, when it sits in the repository. Then walk through the sections below, one per category of the OWASP Mobile Top 10:2024, and note `none found` for a section with no result. A default named here still has to hold in the installed version: check it in `pubspec.lock` and the package's source in `~/.pub-cache` before you rely on it.

Judge impact by what the data is worth. A plugin storing a shopping list in plain SQLite is not a finding; the same plugin storing a session token is.

## Map the attack surface

- **Entry points**: deep links and app links (`intent-filter` in `android/app/src/main/AndroidManifest.xml`, `CFBundleURLTypes` and associated domains in `ios/Runner/Info.plist` and `Runner.entitlements`, the routes the router builds from a URI), exported Android components, platform channels (`MethodChannel`, `EventChannel`, Pigeon), WebView JavaScript channels, push notification payloads, files and text shared into the app, QR codes, the clipboard, speech and other device input.
- **Who reaches each one**: another app on the device, any web page (through a link), the user holding the device, the backend, or an attacker on the network.
- **What leaves the device**: every host the app calls, every SDK that sends data (analytics, crash reporting, ads, speech recognition), and what each one receives.

## M1:2024 Improper Credential Usage

- A secret in Dart code, in `--dart-define` or `--dart-define-from-file`, or in a bundled asset (`.env` loaded by `flutter_dotenv`, a JSON config under `assets:`) ships inside the binary: anyone can extract it. Flag a key that grants more than the app's public calls need, and any backend that treats such a key as proof of who is calling.
- An OAuth flow with a client secret in the app, or without PKCE.
- Credentials or tokens written to logs, to `shared_preferences` or to source control (`google-services.json` and `GoogleService-Info.plist` hold identifiers, not secrets: flag them only when the keys they name are unrestricted).

## M2:2024 Inadequate Supply Chain Security

- An app repository without a committed `pubspec.lock`, a `git:` dependency without a pinned `ref` commit, a `dependency_overrides` block, a package hosted on a custom server.
- A plugin with native code (`android/`, `ios/` in its package) from an unverified publisher, or a discontinued one: `dart pub outdated` and the advisories `dart pub get` prints name them.
- Gradle repositories other than `google()` and `mavenCentral()`, CocoaPods sources other than the trunk, and CI workflows that run third-party actions not pinned to a commit.

## M3:2024 Insecure Authentication/Authorization

- An access check made only in the app: a hidden button, a router redirect, a role flag read from local storage. The backend must enforce it, so trace the request the app sends.
- Biometric login with `local_auth` that only gates a boolean: hooking `authenticate()` to return `true` bypasses it. A real guard unlocks a key held in the Keystore or the Keychain.
- Tokens that never expire, a refresh token kept outside secure storage, a logout that does not revoke the session on the server.

## M4:2024 Insufficient Input/Output Validation

- Deep link parameters that pick a screen, prefill a form or trigger an action (payment, deletion, sharing) without confirmation, and links whose host or path is not checked.
- WebViews: `JavaScriptMode.unrestricted` on a page the app does not control, `addJavaScriptChannel` on a WebView that can navigate to another origin, `runJavaScript` with interpolated input, `loadRequest` or `loadHtmlString` fed by input.
- Raw SQL with string interpolation (`rawQuery`, `rawInsert`, `customSelect`, `customStatement`) instead of bound arguments.
- `launchUrl` with a URI from input (`intent:`, `file:`, `javascript:` schemes), HTML widgets rendering untrusted markup, file names from a download or an archive joined into a path without removing `..`.

## M5:2024 Insecure Communication

- `badCertificateCallback` returning `true`, an `HttpOverrides.global` that relaxes certificate checks, a proxy forced in release builds.
- Cleartext: `http://` endpoints, `android:usesCleartextTraffic="true"` or `cleartextTrafficPermitted="true"` in the network security config, `NSAllowsArbitraryLoads` or a broad exception in App Transport Security.
- Tokens or personal data in URL query strings, which proxies and server logs keep.
- Missing certificate pinning is hardening, not a finding, unless the app handles payments, health or credentials.

## M6:2024 Inadequate Privacy Controls

- Personal data passed to `print`, `debugPrint` or `log` (Android keeps them in logcat in release builds), or to analytics and crash reporting without scrubbing.
- Permissions the features do not need, and usage descriptions (`NS...UsageDescription`) that hide what the data is used for.
- Speech recognition: the platform recognizer may send audio to the vendor's servers. Flag it when the user is not told, or when an on-device option exists and is not used for sensitive speech.
- Sensitive screens visible in the app switcher or in screenshots, secrets copied to the clipboard.

## M7:2024 Insufficient Binary Protections

- Business rules decided only on the device: a premium flag, a price, a quota or a feature unlock read from local storage or computed in Dart. A patched binary or a hooked call changes them.
- A release build without `--obfuscate --split-debug-info`, without code shrinking on Android, or without integrity checks is hardening: report it only when the app relies on the client being genuine.

## M8:2024 Security Misconfiguration

- `android:exported="true"` on an activity, service, receiver or provider without a permission; a `FileProvider` whose paths include `root-path` or `.`; `android:debuggable="true"`.
- `android:allowBackup` left on (check its default for the app's `targetSdkVersion`) while the app stores tokens or personal data: backups copy `shared_prefs` and databases off the device.
- App links without `android:autoVerify="true"` and a matching `assetlinks.json` or `apple-app-site-association`: another app can claim the link. A custom URL scheme can be registered by any app, so an OAuth redirect on one needs PKCE.
- Backend services configured from the repository: Firebase security rules with `allow read, write: if true` or rules that only check `request.auth != null`, storage buckets open to everyone.

## M9:2024 Insecure Data Storage

- Tokens, credentials or personal data in `shared_preferences` (a plain XML or plist file), in an unencrypted SQLite, Drift, Hive or Isar database, in the cache or temporary directory, or in external storage.
- Secure storage used with weak options: `flutter_secure_storage` with a Keychain accessibility that keeps data available while the device is locked, or data that must not survive a reinstall kept in the Keychain.
- Sensitive HTTP responses cached on disk, and files left behind after logout.

## M10:2024 Insufficient Cryptography

- `Random()` instead of `Random.secure()` for tokens, ids that must not be guessed, nonces or keys.
- Hard-coded keys or salts, a fixed or zero IV (`IV.fromLength(16)` in `package:encrypt`), ECB mode, MD5 or SHA-1 for passwords or signatures, home-made encryption.
- A key stored next to the data it protects instead of in the Keystore or the Keychain.

## Web build

Apply when the repository has a `web/` folder or builds with `flutter build web`: the app then runs in a browser, beside the web checklist of [SKILL.md](../SKILL.md).

- Tokens in `shared_preferences` or `flutter_secure_storage` on the web land in `localStorage`, readable by any script on the origin: an XSS steals the session. Prefer an `HttpOnly` cookie set by the backend.
- `HtmlElementView`, `dart:js_interop`, `package:web` or `dart:html` code that writes input into the DOM (`innerHTML`, `setInnerHtml` without a sanitizer), `eval`, or a `postMessage` listener that does not check `event.origin`.
- `web/index.html` without a Content Security Policy, or one with `unsafe-inline` or `unsafe-eval` beyond what the renderer needs; third-party scripts loaded without Subresource Integrity.
- Secrets and `--dart-define` values are in `main.dart.js`, readable by anyone: the M1 rules apply with no binary to slow them down.
- CORS on the backend opened to `*` with credentials for the web build's sake.

## Guards that stop an attack

- The backend checks authorization and validates input itself: a client-side gap is then hardening, not a finding.
- The data at stake is not sensitive: name what an attacker would gain.
- Arguments bound with `?` or Drift `Variable`, instead of interpolated into SQL.
- Dart's `HttpClient` validates certificates unless a callback or an override says otherwise.
- Android 12 and later require `android:exported` on every component with an intent filter: read the merged manifest, plugins add components too.
- Verified app links, and deep links that only open a read-only screen.

## Sinks to grep

`badCertificateCallback`, `HttpOverrides`, `http://`, `usesCleartextTraffic`, `NSAllowsArbitraryLoads`, `exported="true"`, `allowBackup`, `debuggable`, `SharedPreferences`, `rawQuery`, `customSelect`, `customStatement`, `JavaScriptMode.unrestricted`, `addJavaScriptChannel`, `runJavaScript`, `loadHtmlString`, `launchUrl`, `Random()`, `AESMode.ecb`, `IV.fromLength`, `md5`, `sha1`, `print(`, `debugPrint(`, `String.fromEnvironment`, `dotenv`, `local_auth`, `MethodChannel`, `dependency_overrides`.
