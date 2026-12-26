# ExtBox decisions

## Product and architecture

- Rust owns the database. Kotlin has no Room.
- Category is resolved by extension at query time, not stored on files.
- Extras is virtual, not a database row.
- Delete is permanent after confirm. No trash in v1.
- Extension is locked after a custom format is created.
- Full disk walk on every scan. Incremental writes use a generation counter in `settings.scan_generation`.
- `panic = "abort"` is not used because UniFFI needs unwinding.
- Signed integers only across the FFI boundary.
- One `Core` instance in `ExtBoxApp`. ViewModels take an `ExtBoxRepository` so tests can use a fake.
- Kotlin touches storage only through Rust, except `File.exists()` for the "file missing" check, `FileProvider` intents, and media scan.

## Implementation choices

- Built-in seed order: pdf, png, jpg, csv, docx, xlsx, pptx, txt, mp4, mp3, zip, apk. Colors are ARGB values stored as `i64`.
- Settings JSON version is 1. Shape: `version`, `theme`, `custom[]`, `order[]`, `pinned[]`, `hidden[]`, `edits[]`. Unknown fields are ignored. A missing version is invalid.
- `settings` table keys: `theme`, `scan_generation`, `default_sort`, `default_sort_dir`.
- UniFFI error fields are named `msg`, not `message`. UniFFI 0.28 generates a Kotlin `override val message` getter that clashes with a field named `message`. Errors appear in Kotlin as `CoreException` with subclasses `Db`, `Io`, `Invalid`, `NotFound`, `Conflict`.
- The release profile strips symbols, and UniFFI bindgen needs unstripped metadata. `scripts/build_rust.sh` builds the Android `.so` files, then builds the host library and generates Kotlin bindings from `target/debug/libextbox_core.so`.
- Custom extension validation: strip one leading dot, lowercase, 1 to 10 characters, only `a-z` and `0-9`. Aliases (`jpeg`, `jpe`, `tif`) are rejected with "Use jpg" or "Use tiff".
- Built-in format names cannot be changed. `update_category` changes icon and color only for built-ins.
- Rename to the same name is a no-op that returns the current entry. Renaming a file that was not indexed inserts a row for it.
- `forget_file` removes the index row only.
- Reorder is done with `sh.calvin.reorderable:reorderable:2.4.0`. Moving is allowed only between cards with the same pinned state. Extras is not part of the reorder grid and always stays last.
- Theme values: `system`, `light`, `dark`. The value comes from the settings table (default `system`). There is no theme picker in v1; import and export carry the value.
- Empty extension is a valid file group in Extras. It cannot be promoted to a custom format because custom formats need at least one character. The "no extension" group has no Promote button.
- SDK location for local builds is in `local.properties` (git-ignored). Release signing values are in `keystore.properties` (git-ignored).
- The build needs JDK 17, Rust stable, cargo-ndk, Android NDK 28, and Android SDK platform 35.

## Release measurements

Recorded after the release build. See the end of this file.

- Release build (2026-12-16, this machine, no device attached): `app-arm64-v8a-release.apk` is 4,406,757 bytes (4.2 MiB). `app-armeabi-v7a-release.apk` is 3,967,667 bytes (3.8 MiB). R8 minify and resource shrink are on. Signed with the local `extbox.jks` (git-ignored).
- Cold start time and scan time on a real device are not measured yet. No Android device or emulator was connected.

## Theme (Toolbench)

- Colour tokens from the Toolbench brief live in `ui/theme/Theme.kt` (`BenchPalette`, light and dark sets) and are exposed to screens through `LocalBenchPalette`. Screens use these tokens, not raw hex values.
- Dark is the main direction: bench `#111110`, surface `#1C1C1A`, lines `#2A2A27`, gold accent `#E5C76B`. Light uses warm paper tones: bench `#F3F2EE`, surface `#FBFAF7`, ink `#1A1917`.
- Primary buttons use ink fill in light mode and gold fill in dark mode. Gold also marks focus (`--ring`), the selected icon or colour, and the scan progress.
- The top bar has a "Local" pill with a dot. Cards use 1 px line borders with no shadow. Elevation shadow shows only while a card is being dragged.
- Radius: 6 dp inputs and icon tiles, 8 dp cards and buttons, 12 to 14 dp dialogs and sheets.
- Type: body 15 sp with 23 sp line height, tighter tracking on headings. Inter and JetBrains Mono are not bundled; the app uses the system sans font and `FontFamily.Monospace` for file sizes, dates and counts.
- Theme setting key stays `theme` with values `system`, `light`, `dark`. Settings has an Appearance section that cycles system, light, dark and saves the value. The app reads it at start and when it changes.
- Category colours are muted hue tints from the brief: PDF amber (55), images orange (25), text teal (175), office violet (295), media blue (235), archives and APK indigo (265), security red (355), data green (85). The same 12 swatches are in the format colour picker. Old installed databases keep their stored colours; a fresh install gets the new seed colours.
- Labels use sentence case. "NO EXTENSION" and "EXTRAS" became "No extension" and "Extras".
- Route changes use a 260 ms opacity fade. No looping animation.
- The Toolbench repo files (`tokens.css`, `ui.css`, `ui.tsx`, `COLOR-SCHEME.md`, `contrast.mjs`) are not in this workspace, so their values were applied by hand to Compose. The contrast script was not run.

## UI components (Toolbench)

- Bottom bar: Home, Extras, +, Settings. The center + is a 48 dp gold circle with a 1 px line border. It opens a bottom sheet with "Add format" and "Scan files". Active tab shows a filled icon, ink colour, and a 2 dp gold bar on the top edge. The bar is 64 dp plus the system nav inset, surface colour, 1 px top line, no shadow.
- Top bar: `BenchTopBar`, 52 dp plus status inset, surface colour, 1 px bottom line. Home shows the 2x2 brand mark, title, "Local" pill, theme toggle, search, and reorder buttons. Other screens show a back arrow, title, and optional mono counter (file count in a category). Search and Theme are not on sub-screens.
- Global search: new Rust call `search_files(query, limit)` with the same LIKE escaping as `list_files`. The Home search icon opens a Search screen with a 250 ms debounce. Tap opens the file; a missing file is removed from the index.
- Cards and rows: flat cards with 1 px line border, 8 dp radius, 24 dp tinted icon tile (5 dp radius). Category name 14 sp semibold; extension and counts in mono 12.5 sp. Category cards dim the press state to surface-2 in 110 ms. ToolCard hover/lift is not used because Android has no hover.
- File rows: 24x32 tinted file badge, name, mono "size · date", parent folder, and an overflow button that opens the same actions sheet as long press.
- Chips: 28 dp high, 6 dp radius, gold fill with dark ink when selected. Used for the Theme control in Settings.
- Settings: Theme row has three chips (System, Light, Dark). Motion switch stores `motion` = `on`/`off`; when off, screen fades last 0 ms. Other rows are unchanged: hidden categories, reset order, export, import. Default view mode, language, clear cache, and footer links are not part of ExtBox and were not added.
- Toast: `BenchSnackbarHost` draws surface-2 with a 1 px line and 8 dp radius. Material's default 4 s duration is kept (brief says 3 s; Snackbar duration is not set per call).
- Bottom sheets use surface colour, 14 dp top radius, and a 36x4 line-strong handle. Scan progress is a 4 dp line with gold fill and a line-coloured track.
- PDF-only components from the brief were not added because ExtBox is not a PDF app: DropZone, Viewer, Editor toolbar, Signature pad, Result screen, and command palette.
- The Toolbench source files were not available, so `Button`, `Field`, `Panel`, and similar components were mapped to Compose equivalents by hand.

## Logo, lightness, speed

- App icon is the attached `extbox-logo.svg`, copied to `design/extbox-logo.svg`. PNGs were rendered with resvg 0.45 and JetBrains Mono Bold/ExtraBold. Legacy icon: `mipmap-xxxhdpi/ic_launcher.png` (192 px). Adaptive icon: `mipmap-anydpi-v26/ic_launcher.xml` with `#111110` background and `mipmap-xxxhdpi/ic_launcher_foreground.png` (432 px, logo at 72 dp inside the 108 dp safe area). The old vector placeholder icon was removed.
- Release size (2026-12-17): arm64 APK 3,758,757 bytes (3.6 MiB, was 4.4 MB), armv7 APK 3,303,283 bytes (3.1 MiB, was 4.0 MB). Main change: Rust release `opt-level = "s"` (arm64 library 2.80 MB to 2.14 MB). Also removed unused Kotlin metadata and dependency info from the APK.
- Startup: the database open, migration, seed, and first setting reads run on an IO thread in `ExtBoxApp`. The UI shows the permission screen at once; Home waits for a ready flag, which is normally already done. If init fails, the app shows a short message instead of crashing.
- Home refreshes on resume, but the first resume is skipped to avoid loading twice at start. Home category counts and Extras count load in parallel. Category reload runs the count query and the first page query in parallel.
- Still on the main thread: Compose layout and the ViewModel factories. Scanning already runs on its own Rust thread with batched writes.
- No instrumentation was run on a device. APK size and Rust library size are measured; cold start time is not measured.

## Duotone icons and versioning

- Category, Extras, file row, and Format picker icons use custom 32x32 Compose Canvas duotone offset-layer drawings in `ui/common/DuotoneIcons.kt` instead of Material outlined vectors. Each icon draws a `+2.2` offset pastel back layer, theme-aware face fill (`surface` in light mode, `surface2` in dark mode), category accent fill, and `ink` strokes.
- `BuildConfig.VERSION_NAME` is enabled and displayed in Settings -> About (`v<versionName>`).
- Gradle names all APK outputs `extbox-v<versionName>-<abi>-<buildType>.apk` via `applicationVariants.all`.
