# ExtBox release rules

- Version bumps by one on every release: `pubspec.yaml` `version: X.Y.Z+N` becomes `X.Y.(Z+1)+(N+1)`.
  Update the version text in `lib/screens/settings_screen.dart` to match.
- APK names carry the version: `extbox_vX.Y.Z.apk` plus `extbox_vX.Y.Z-arm64-v8a.apk`,
  `extbox_vX.Y.Z-armeabi-v7a.apk`, `extbox_vX.Y.Z-x86_64.apk`.
- Every version goes to GitHub Releases as its own release (tag `vX.Y.Z`) with its APKs attached.
- Never delete or overwrite old releases or their APK files. They stay on GitHub as release history.
- Update the download link in `docs/index.html` to the newest release APK.
