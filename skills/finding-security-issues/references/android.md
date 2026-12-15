# Android checks

Read with [flutter.md](flutter.md) when the Android app is part of a Flutter repository. Each section is one control group of the OWASP MASVS: walk through all of them and note `none found` for a section with no result.

Read the **merged** manifest, not only the app's: plugins and libraries add components, permissions and `tools:replace` overrides. Build it with `./gradlew :app:processReleaseManifest` when the repository allows, or read each plugin's `AndroidManifest.xml` in `~/.pub-cache`. Check every default against the app's `targetSdkVersion` and `minSdkVersion` in `android/app/build.gradle(.kts)`: a protection that starts at a newer API level does not exist on the older devices `minSdk` still admits.

## MASVS-STORAGE

- `SharedPreferences`, `DataStore`, Room or SQLite files, and files under `getFilesDir()` are private to the app but plain text: a backup, a rooted device or a debuggable build exposes them. Flag tokens, keys or personal data there.
- External storage (`getExternalFilesDir`, `Environment.getExternalStorage*`, `MediaStore` without scoping): readable by other apps on older API levels. `requestLegacyExternalStorage="true"` keeps that behaviour.
- `MODE_WORLD_READABLE` or `MODE_WORLD_WRITEABLE`, files created with permissive modes, a `ContentProvider` that serves files from a path built from the URI.
- Backups: `android:allowBackup` (on by default), `android:fullBackupContent` and `android:dataExtractionRules` (API 31 and later) must exclude the files that hold secrets, or the app must keep secrets in the Keystore, which is never backed up.
- Logs (`Log.d`, `println`, `Timber` without a release tree), crash reports and `WebView` caches holding sensitive data; the keyboard cache on fields without `inputType="textPassword"` or `textNoSuggestions`.

## MASVS-CRYPTO

- Keys hard-coded in Kotlin or Java, in `res/values/strings.xml`, in `BuildConfig` fields or in `gradle.properties`.
- `Cipher.getInstance("AES")` (ECB by default), `AES/ECB`, `DES`, `RC4`, `AES/CBC` without a MAC, a static or zero IV, `MessageDigest` with `MD5` or `SHA-1` for integrity, `java.util.Random` for secrets instead of `SecureRandom`.
- Keystore keys created without `setUserAuthenticationRequired` where a biometric gate depends on them, without `setIsStrongBoxBacked` when the threat model demands it, or exported raw to app storage.
- `EncryptedSharedPreferences` and `EncryptedFile` (Jetpack Security, now deprecated): note it, and check the replacement still keeps the key in the Keystore.

## MASVS-AUTH

- `BiometricPrompt` whose result is only checked as a callback (`onAuthenticationSucceeded` sets a flag) instead of unlocking a `CryptoObject` bound to a Keystore key: Frida bypasses the flag.
- `setAllowedAuthenticators(DEVICE_CREDENTIAL)` or weak biometrics for a high-value action; a key not invalidated on new biometric enrollment (`setInvalidatedByBiometricEnrollment(false)`).
- An `AccountManager` authenticator or account type other apps can read; session tokens passed in an `Intent` extra.

## MASVS-NETWORK

- `res/xml/network_security_config.xml`: `cleartextTrafficPermitted="true"` (globally or for a domain), `<certificates src="user" />` outside `debug-overrides` (trusts user-installed CAs: anyone with the device intercepts traffic), `overridePins="true"`, pins without a backup pin or with an expiration already passed.
- `android:usesCleartextTraffic="true"`, which is the default below API 28.
- Custom `X509TrustManager` whose `checkServerTrusted` is empty, `HostnameVerifier` returning `true`, `SSLSocketFactory` without hostname verification, OkHttp `CertificatePinner` with the wrong host pattern, `WebViewClient.onReceivedSslError` calling `handler.proceed()`.

## MASVS-PLATFORM

- **Exported components**: an `activity`, `service`, `receiver` or `provider` with `android:exported="true"` or an intent filter (exported by default below API 31) and no `android:permission`, or a permission of `protectionLevel="normal"` any app can request. Trace what each one does with the extras it receives.
- **Intents**: intent redirection (an activity that starts an `Intent` taken from an extra, `getParcelableExtra("intent")`), implicit intents carrying sensitive data, `PendingIntent` without `FLAG_IMMUTABLE` or with an empty base intent, sticky or ordered broadcasts carrying tokens, `registerReceiver` without `RECEIVER_NOT_EXPORTED` on API 33 and later.
- **Deep links and App Links**: `android:autoVerify="true"` with a valid `/.well-known/assetlinks.json` for every host, an intent filter on `http` or `https` without verification (any app can claim the link), parameters that reach a WebView, a file path, a SQL query or a privileged action.
- **Content providers**: `grantUriPermissions="true"` on a provider whose files include secrets, a `FileProvider` with `root-path` or `path="."`, `openFile` that resolves `..`, `query` that concatenates the selection into SQL.
- **WebViews**: `setJavaScriptEnabled(true)` with content from outside the app, `addJavascriptInterface` (any page loaded can call it), `setAllowFileAccess(true)`, `setAllowUniversalAccessFromFileURLs(true)`, `setAllowFileAccessFromFileURLs(true)`, `shouldOverrideUrlLoading` that loads any URL.
- **Screen and input**: `FLAG_SECURE` missing on screens that show secrets or payment data, tapjacking on sensitive buttons (`filterTouchesWhenObscured`), the clipboard (`ClipboardManager`) holding secrets without `EXTRA_IS_SENSITIVE`.
- **Task hijacking**: `android:taskAffinity` set to another package or `launchMode="singleTask"` on the main activity, below API 30 (StrandHogg).

## MASVS-CODE

- `minSdkVersion` below what still gets platform security updates, without a reason; a `targetSdkVersion` that keeps legacy behaviour (`exported`, scoped storage, cleartext).
- Dependencies: Gradle repositories other than `google()` and `mavenCentral()`, dynamic versions (`1.+`, `latest.release`), no dependency verification (`gradle/verification-metadata.xml`) where the repository pins everything else.
- Native code (`jni/`, `cpp/`, `.so` in `jniLibs`): `strcpy`, `sprintf`, `system()`, unchecked lengths from Java arguments.
- Dynamic code loading: `DexClassLoader`, `PathClassLoader` on a downloaded file, `Runtime.exec` with input, reflection on a class name read from input, `Serializable` or `Parcelable` read from another app (`getSerializableExtra` on an exported component).
- `android:debuggable="true"` or a release build type with `isDebuggable = true`, the `debug` signing config used for `release`, a keystore or its passwords committed to the repository.

## MASVS-RESILIENCE

- `isMinifyEnabled = false` or no R8 for the release build, Flutter's `--obfuscate` missing: hardening, report it only when the app relies on the client being genuine (paid features, anti-fraud, DRM).
- Root, emulator, debugger and tampering checks (Play Integrity API) done only on the device and acted on locally: a hook flips the result. The verdict must be checked on the server, with a nonce.
- `android:extractNativeLibs`, unsigned or v1-only signing schemes, `minSdk` that allows the Janus attack (v1 signing only, below API 24).

## MASVS-PRIVACY

- `uses-permission` entries no feature needs, `ACCESS_BACKGROUND_LOCATION`, `READ_PHONE_STATE`, `QUERY_ALL_PACKAGES`, `READ_CONTACTS`, `RECORD_AUDIO` used outside a visible user action, permissions added by plugins.
- Device identifiers (`ANDROID_ID`, IMEI, MAC address, advertising id) sent to the backend or to SDKs without consent, analytics initialised before consent.
- The Data safety section of the Play Console contradicted by what the code sends.

## Sinks to grep

`exported="true"`, `<intent-filter`, `autoVerify`, `allowBackup`, `fullBackupContent`, `dataExtractionRules`, `usesCleartextTraffic`, `cleartextTrafficPermitted`, `certificates src="user"`, `debuggable`, `requestLegacyExternalStorage`, `MODE_WORLD_`, `getExternalStorage`, `getExternalFilesDir`, `checkServerTrusted`, `HostnameVerifier`, `onReceivedSslError`, `handler.proceed`, `setJavaScriptEnabled`, `addJavascriptInterface`, `setAllowFileAccess`, `setAllowUniversalAccessFromFileURLs`, `getParcelableExtra`, `getSerializableExtra`, `startActivity(`, `PendingIntent.get`, `FLAG_MUTABLE`, `registerReceiver`, `rawQuery`, `execSQL`, `openFile`, `root-path`, `DexClassLoader`, `Runtime.getRuntime().exec`, `Cipher.getInstance`, `MessageDigest.getInstance`, `java.util.Random`, `onAuthenticationSucceeded`, `FLAG_SECURE`, `taskAffinity`, `Log.d`, `storeFile`, `storePassword`.
