# ExtBox

Offline Android file previewer. Uses Storage Access Framework (SAF) only.
No all-files access permission, no internet, no accounts.

## Setup

1. Install Flutter SDK (3.14+) and Android SDK (minSdk 26).
2. `flutter pub get`
3. `flutter run` (debug) or `flutter build apk --release`.

## AndroidManifest notes

- No `INTERNET` permission is declared (app is fully offline).
- No `READ_EXTERNAL_STORAGE` / `MANAGE_EXTERNAL_STORAGE`: access is via SAF URIs
  picked by the user with `saf_util`.
- `minSdkVersion` is 26 (Android 8.0).
- File sharing/opening is handled by `open_filex` and `share_plus`.

## Structure

- `lib/core` - models, services (SAF, storage, thumbnails, recycle bin), utils, theme.
- `lib/screens` - home, browser, recent, favorites, recycle bin, viewer router.
- `lib/viewers` - image, pdf, video, audio, text, csv, unsupported.
- `lib/widgets` - shared UI.

## Features

- Add/remove folders via SAF; files referenced in place.
- Grid/list browser with sort and filename search.
- Long-press action sheet; multi-select bar (share, delete, favorite).
- Viewers: images (pinch zoom, swipe), PDF, video, audio, text/code, CSV.
- Text/CSV capped at 5 MB with "Open with" banner.
- Delete moves to in-app recycle bin, auto-purged after 30 days.
- Recent (last 50) with clear; favorites in shared_preferences.
- Thumbnails cached on demand, capped at 200 MB.
- Dark (default) / light theme with gold accent.
