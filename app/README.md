# Claude Remote One app

Flutter app (iPhone, Android, macOS) for the Claude Remote One hub: chat with the manager, voice calls, the projects board, and Claude sign-in from the phone. Setup is in the [main README](../README.md).

```bash
flutter pub get
flutter run -d macos
flutter analyze && flutter test
```

Set your own bundle identifiers before signing (`app/ios`, `app/macos`, `app/android`).
