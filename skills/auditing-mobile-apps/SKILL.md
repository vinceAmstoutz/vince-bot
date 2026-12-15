---
name: auditing-mobile-apps
description: "Audits a Flutter repository for security: its Dart code, its native Android and iOS apps against the OWASP MASVS and Mobile Top 10, and the backend it calls against the OWASP API Security Top 10, and turns what it can trace into verified, deduplicated issues. ALWAYS load when the security audit job asks to audit a Flutter repository. DO NOT open a security issue on a Flutter app without this skill: the native projects hold most of what an attacker on the device reaches, every finding needs its own trace through the code, and nothing is disclosed on a public repository. SKIP for a Symfony repository (use `triaging-security-findings`) and for the weekly audit of the whole repository (use `weekly-audit`)."
---

# Auditing mobile apps

Load the `working-in-a-repository` skill and the `finding-security-issues` skill first, then read its [flutter.md](../finding-security-issues/references/flutter.md) for the Dart side and [android.md](../finding-security-issues/references/android.md) and [ios.md](../finding-security-issues/references/ios.md) for the native apps, and [mobile-backend.md](../finding-security-issues/references/mobile-backend.md) for the backend the app calls.

| File in `$AGENT_CONTEXT` | Holds                         |
| ------------------------ | ----------------------------- |
| `open-issues.json`       | The repository's open issues. |
| `labels.json`            | The repository's labels.      |

No auditor ran before you: you find the candidates, then verify them.

## 1. Map the native apps

Find each Flutter app: a `pubspec.yaml` beside an `android/` or `ios/` folder. For each one, list in your notes:

- **Android**: `android/app/src/main/AndroidManifest.xml` and the manifests of other source sets (`debug`, `profile`, flavors), `android/app/build.gradle(.kts)` (`applicationId`, `minSdk`, `targetSdk`, `release` signing and shrinking), `res/xml/` (network security config, backup rules, file provider paths), and the Kotlin or Java sources (`MainActivity`, platform channels, receivers, services).
- **iOS**: `ios/Runner/Info.plist`, `Runner.entitlements`, `ios/Podfile` and `Podfile.lock`, `project.pbxproj` (deployment target, build settings per configuration), and the Swift or Objective-C sources (`AppDelegate`, platform channels, extensions).
- **Plugins**: the plugins of `pubspec.lock` that carry native code. Their manifests merge into the app's: an exported component or a permission can come from a plugin, not from the app.
- **Bridges**: every `MethodChannel`, `EventChannel` or Pigeon API, with the Dart side that calls it and the native side that answers.
- **Backend**: every host the app calls (base URLs, `--dart-define` values, config assets), the API description when one exists (OpenAPI, GraphQL schema), and the server side the repository holds: `functions/`, `server/`, `supabase/`, `firebase.json`, `firestore.rules`, `storage.rules`, `database.rules.json`, migrations.

## 2. Find the candidates

Walk through every section of [flutter.md](../finding-security-issues/references/flutter.md) against the Dart code, then every section of [android.md](../finding-security-issues/references/android.md) and [ios.md](../finding-security-issues/references/ios.md) against the native projects: note `none found` for a section with no result. Give most weight to what only the native side shows:

- **Exposure**: exported components and intent filters, deep links and app links with their verification files, custom URL schemes, content providers, App Groups and shared Keychain access groups.
- **Platform defaults**: `allowBackup` and the backup rules, cleartext traffic and App Transport Security exceptions, `debuggable`, the `minSdk` and the iOS deployment target that set which platform protections exist.
- **Storage**: where the native code and the plugins write (shared preferences, `NSUserDefaults`, files, Keychain accessibility, Keystore keys).
- **Native code**: a platform channel handler that trusts its arguments (paths, URLs, intents, SQL), a `WebView` set up natively, an intent built from data another app sent.
- **Build**: release signing kept in the repository, a release build type left debuggable or unshrunk, a Pod or a Gradle repository from an untrusted source.

Then walk through every section of [mobile-backend.md](../finding-security-issues/references/mobile-backend.md) against the server side the repository holds. When the backend lives elsewhere, list in `summary.md` each check the app relies on the server to make (ownership of an id it sends, a price, a role, a receipt) as `to verify on the backend`: never as a finding you could not trace.

## 3. Verify every candidate

For each candidate:

1. Read the code and the merged configuration at its location, including what plugins add.
2. Trace it from the attacker (another app, a web page, the network, the person holding the device) to the impact, file by file.
3. Look for the guards of [flutter.md](../finding-security-issues/references/flutter.md#guards-that-stop-an-attack) that could stop it, and for platform defaults of the `targetSdk` or the deployment target. Prove a default from the platform documentation for that version, never from memory.

Give each candidate exactly one verdict: `confirmed`, `dropped: <guard>` with its file and line, `dropped: not traced`, `duplicate of #<number>`, or `merged into <candidate>`, as the `triaging-security-findings` skill defines them.

## 4. Write the issues

Write `$AGENT_OUT/issues.json` as `[{"title": "...", "body": "...", "labels": ["..."]}]`, the most severe first, five at most:

- `title`: the weakness and where, under 70 characters.
- `body`, in this order: the severity, the OWASP Mobile Top 10 category of [flutter.md](../finding-security-issues/references/flutter.md) (such as `M8:2024 Security Misconfiguration`), the attack path with file and line links on the default branch, the impact, the fix, how to verify it, and a fingerprint (the category, the file and the setting or symbol), so later runs recognise it.
- `labels`: only labels the repository already has (`security` when it exists).

When the repository is public, write no issue: leave `issues.json` as `[]` and put the confirmed findings in `summary.md` for the owner.

## 5. Write the summary

Write `summary.md` with one line per candidate: its fingerprint, its verdict, and the file and line that justify the verdict. Then one line per section of `flutter.md` that found nothing, so the owner sees that it was checked.
