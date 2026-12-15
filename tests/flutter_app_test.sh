#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { echo "FAIL: $1" >&2; exit 1; }

tree() { # path...
  printf '%s\n' "$@" | jq -R . | jq -sc '{tree: map({path: .})}'
}
flutter_app() { tree "$@" | jq -e -f "$root/scripts/flutter-app.jq" > /dev/null; }

flutter_app pubspec.yaml apps/mobile/pubspec.yaml apps/mobile/android/app/src/main/AndroidManifest.xml \
  || fail 'a pubspec.yaml beside an Android app is a Flutter app'
! flutter_app settings.gradle.kts android/app/src/main/AndroidManifest.xml \
  || fail 'an Android app with no pubspec.yaml beside it is not a Flutter app'
flutter_app pubspec.yaml ios/Runner.xcodeproj/project.pbxproj \
  || fail 'a pubspec.yaml beside an iOS app is a Flutter app'

echo 'flutter_app_test: ok'
