# Freewrite (Flutter)

A minimal, distraction‑free writing app built with Flutter. Freewrite focuses on a calm typing experience with autosave, subtle word count, light/dark themes, and simple export/sharing.

## Features

- Distraction‑free editor with monospaced typography (IBM Plex Mono)
- Automatic local autosave every time you pause typing (~800 ms debounce)
- Persistent draft stored on device at `freewrite_draft.txt`
- Subtle overlay showing current word count; hides after inactivity
- Share/export your writing as plain text or a `.txt` file
- Keeps the screen awake while writing (no auto‑lock)
- Light and dark themes out of the box
- Runs on Android, iOS, Web, and Desktop (macOS/Windows/Linux)

## Quick start

### Prerequisites

- Flutter (stable channel)
- Dart SDK 3.8 or newer (comes with recent Flutter versions)
- Xcode (for iOS/macOS) or Android Studio/SDK (for Android)

### Clone and run

```bash
git clone <this-repo-url>
cd Malik-sFreeWrite/freewrite_mobile
flutter pub get
flutter run
```

Tip: Select your target device in your IDE or via `flutter devices`.

## Build

Android (APK):

```bash
flutter build apk --release
```

iOS (requires code signing):

```bash
flutter build ios --release
```

Web:

```bash
flutter build web --release
```

macOS:

```bash
flutter build macos --release
```

Windows:

```bash
flutter build windows --release
```

Linux:

```bash
flutter build linux --release
```

## How it works (implementation notes)

- Editor: A single `TextField` fills the screen for uninterrupted typing.
- Autosave: Draft text is written to the app documents directory at `freewrite_draft.txt` using a short debounce (~800 ms) to avoid excessive I/O.
- Word count: A bottom overlay shows the live word count and fades out after ~3 seconds of inactivity; it reappears on tap/scroll/typing.
- Share: Uses `share_plus` to share the current text and a temporary `.txt` file for convenience.
- Wakelock: Uses `wakelock_plus` to keep the screen awake while the editor is open.
- Theming: Uses `google_fonts` (IBM Plex Mono) with light and dark themes.

Key entry point: `lib/main.dart`.

## Project structure

- `lib/main.dart` — App entry point and UI
- `test/` — Example widget test(s)
- `android/`, `ios/`, `macos/`, `linux/`, `windows/`, `web/` — Platform scaffolding

## Dependencies

- `google_fonts` — App typography
- `path_provider` — Access to app document and temp directories
- `share_plus` — Share the current note/text file
- `wakelock_plus` — Prevent device from sleeping while writing
- `cupertino_icons` — iOS-styled icon set

See `pubspec.yaml` for exact versions.

## Testing

```bash
flutter test
```

## Troubleshooting

- iOS build issues: Ensure CocoaPods is installed (`sudo gem install cocoapods`) and run `pod repo update` if needed.
- Android build issues: Open the project in Android Studio and let it install any missing SDK components.
- General: Try `flutter clean && flutter pub get` and confirm you’re on Flutter stable.

## Contributing

Issues and pull requests are welcome. If you plan a larger change, please open an issue first to discuss.

Suggested contributions:

- Optional settings (font size, line height, theme toggle)
- Export options (Markdown, PDF)
- Basic formatting helpers

## License

No license file is included yet. Add a `LICENSE` file to define how this software may be used and distributed.

## Acknowledgements

- Built with Flutter
- Typeface: IBM Plex Mono via Google Fonts
