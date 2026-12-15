# iOS checks

Read with [flutter.md](flutter.md) when the iOS app is part of a Flutter repository. Each section is one control group of the OWASP MASVS: walk through all of them and note `none found` for a section with no result.

Read `ios/Runner/Info.plist`, `Runner.entitlements` (and the entitlements of every extension target), `project.pbxproj` for build settings per configuration, `ios/Podfile` with `Podfile.lock`, `Package.resolved` for Swift packages, and the Swift and Objective-C sources. Plugins bring their own Pods and privacy manifests: read them too. Check every default against the deployment target (`IPHONEOS_DEPLOYMENT_TARGET`): a protection that starts at a newer iOS version does not exist on the devices the target still admits.

## MASVS-STORAGE

- `UserDefaults`, plists, Core Data, SQLite and Realm files hold plain text, and land in iCloud and iTunes backups unless marked `isExcludedFromBackup`. Flag tokens, keys or personal data there.
- Files written without a Data Protection class, or with `NSFileProtectionNone` or `completeUntilFirstUserAuthentication` where `complete` fits; the `com.apple.developer.default-data-protection` entitlement missing.
- Keychain items with `kSecAttrAccessibleAlways` or `kSecAttrAccessibleAlwaysThisDeviceOnly` (deprecated), `kSecAttrAccessibleAfterFirstUnlock` for secrets only needed while unlocked, a non-`ThisDeviceOnly` class for secrets that must not migrate to another device through a backup. Keychain items survive an uninstall: a reinstall finds the last user's session.
- `keychain-access-groups` and App Groups (`com.apple.security.application-groups`) shared with an extension or another app of the team that does not need the secret.
- `NSLog`, `print` and `os_log` with `%{public}` on sensitive values; `URLCache` and `WKWebView` caches of authenticated responses; the keyboard cache and autocorrect on secret fields (`isSecureTextEntry`, `autocorrectionType = .no`); the snapshot iOS takes when the app goes to the background.
- Pasteboard: `UIPasteboard.general` holding secrets without `localOnly` and an `expirationDate`.

## MASVS-CRYPTO

- Keys or salts hard-coded in Swift, Objective-C, plists or `xcconfig` files.
- `CommonCrypto` with `kCCOptionECBMode`, a static or zero IV, `kCCAlgorithmDES` or `3DES`, `CC_MD5` or `CC_SHA1` for integrity or passwords, `arc4random` or `rand()` where `SecRandomCopyBytes` is needed.
- Keys stored outside the Keychain or the Secure Enclave (`kSecAttrTokenIDSecureEnclave`), keys exported raw to a file.

## MASVS-AUTH

- `LAContext.evaluatePolicy` whose result is only a `Bool` in the reply block: hooking it returns `true`. A real guard reads a Keychain item protected by `SecAccessControlCreateWithFlags` with `.biometryCurrentSet` or `.userPresence`.
- `.biometryAny` where a new enrollment should invalidate the key, `deviceOwnerAuthentication` (passcode fallback) for an action that should need biometrics, `touchIDAuthenticationAllowableReuseDuration` set high.
- Sign in with Apple or OAuth callbacks without `state` or a nonce, `ASWebAuthenticationSession` replaced by a `WKWebView` that can read the user's credentials.

## MASVS-NETWORK

- App Transport Security in `Info.plist`: `NSAllowsArbitraryLoads`, `NSAllowsArbitraryLoadsInWebContent`, `NSAllowsArbitraryLoadsForMedia`, `NSExceptionAllowsInsecureHTTPLoads` or `NSExceptionMinimumTLSVersion` below `TLSv1.2` for a domain that carries user data.
- `URLSessionDelegate` `didReceive challenge` that answers `.useCredential` with `URLCredential(trust:)` without evaluating the trust (`SecTrustEvaluateWithError`), Alamofire `DisabledTrustEvaluator` or `ServerTrustManager` with `allHostsMustBeEvaluated: false`.
- `NSPinnedDomains` or a pinning library with no backup pin, pins on the leaf certificate only, or pinning disabled in release.

## MASVS-PLATFORM

- **URL schemes**: `CFBundleURLTypes` schemes are claimable by any app; `application(_:open:options:)` and `scene(_:openURLContexts:)` that act on parameters (login, payment, file paths, WebView URLs) without checking them. An OAuth redirect on a custom scheme needs PKCE.
- **Universal links**: `com.apple.developer.associated-domains` with `applinks:` hosts whose `apple-app-site-association` files are missing or too broad (`"paths": ["*"]`, `"components"` matching every path); `continueUserActivity` handlers that trust the URL.
- **WebViews**: `UIWebView` (deprecated, no isolation), `WKWebView` with `javaScriptEnabled` on content from outside the app, `WKScriptMessageHandler` reachable from any origin it loads, `allowFileAccessFromFileURLs`, `loadFileURL(_:allowingReadAccessTo:)` given a broad directory, `evaluateJavaScript` with interpolated input.
- **Extensions and sharing**: share, action and keyboard extensions that read the App Group; `UIActivityViewController` exporting secrets; custom keyboards allowed on secret fields (`shouldAllowExtensionPointIdentifier`).
- **Screen**: sensitive screens visible in the app switcher snapshot or in screen recordings (`UIScreen.capturedDidChangeNotification`).

## MASVS-CODE

- A deployment target older than the iOS versions Apple still patches, without a reason.
- Pods from sources other than the CocoaPods trunk, `:git` Pods without a `:commit` or `:tag`, a `Podfile.lock` or `Package.resolved` not committed, Swift packages pinned to a branch.
- Objective-C format string bugs (`NSLog(input)`, `stringWithFormat:input`), `strcpy`, `sprintf`, `system()`, `NSKeyedUnarchiver` without `requiresSecureCoding`, `NSCoding` instead of `NSSecureCoding` for data from outside the app.
- Debug settings in the `Release` configuration: `ENABLE_TESTABILITY`, `DEBUG_INFORMATION_FORMAT` without stripping, `get-task-allow` in release entitlements, `#if DEBUG` code paths that open backdoors (test accounts, environment switchers) and ship in release.

## MASVS-RESILIENCE

- Jailbreak, debugger and tamper checks acted on only on the device: a hook flips the result. Apple's App Attest (`DCAppAttestService`) and DeviceCheck must be verified on the server, with a challenge.
- Missing `--obfuscate` for the Flutter code and symbols not stripped: hardening, report it only when the app relies on the client being genuine.

## MASVS-PRIVACY

- `NS...UsageDescription` keys for permissions no feature needs (`NSLocationAlwaysAndWhenInUseUsageDescription`, `NSContactsUsageDescription`, `NSMicrophoneUsageDescription` outside a visible action), descriptions that hide the real use.
- `PrivacyInfo.xcprivacy` missing, or declaring less than the app and its SDKs collect; required-reason APIs (`UserDefaults`, file timestamps, `systemUptime`, disk space) used without a declared reason.
- `ASIdentifierManager` (IDFA) read before `ATTrackingManager` authorisation, device fingerprinting, analytics initialised before consent.
- `SFSpeechRecognizer` without `requiresOnDeviceRecognition` when the speech is sensitive: audio goes to Apple's servers.

## Sinks to grep

`NSAllowsArbitraryLoads`, `NSExceptionAllowsInsecureHTTPLoads`, `NSExceptionMinimumTLSVersion`, `CFBundleURLTypes`, `associated-domains`, `application-groups`, `keychain-access-groups`, `get-task-allow`, `kSecAttrAccessibleAlways`, `kSecAttrAccessibleAfterFirstUnlock`, `NSFileProtectionNone`, `isExcludedFromBackup`, `UserDefaults`, `UIPasteboard`, `NSLog`, `%{public}`, `useCredential`, `URLCredential(trust`, `DisabledTrustEvaluator`, `evaluatePolicy`, `biometryAny`, `UIWebView`, `javaScriptEnabled`, `WKScriptMessageHandler`, `allowFileAccessFromFileURLs`, `evaluateJavaScript`, `open url`, `openURLContexts`, `continueUserActivity`, `NSKeyedUnarchiver`, `requiresSecureCoding`, `stringWithFormat`, `kCCOptionECBMode`, `CC_MD5`, `CC_SHA1`, `arc4random`, `SecRandomCopyBytes`, `ASIdentifierManager`, `requiresOnDeviceRecognition`, `ENABLE_TESTABILITY`, `#if DEBUG`.
