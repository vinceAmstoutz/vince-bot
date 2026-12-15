# A repository is a Flutter app when its git tree holds a pubspec.yaml beside an Android or an iOS app.
[.tree[].path] as $paths
| any($paths[] | capture("^(?<project>(.*/)?)(android/app/src/main/AndroidManifest\\.xml|ios/Runner\\.xcodeproj/project\\.pbxproj)$").project;
    (. + "pubspec.yaml") as $pubspec | $paths | index([$pubspec]) != null)
