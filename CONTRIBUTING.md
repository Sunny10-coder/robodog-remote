# Contributing to Robodog Remote

Robodog Remote is a Flutter app that drives a Rapidpower Bluetooth robot dog. The command bytes in `assets/protocol.json` are still placeholders. Behaviour that is already implemented (scan, connect, repeat-while-held, stop, voice, demo mode) is what the tests lock in.

## Setup

1. Install Flutter stable **3.50.3** (the same version as [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml)) so the Dart SDK satisfies `sdk: ^3.14.3` in `pubspec.yaml`.
2. To build an Android APK, install JDK 17 and an Android SDK with compile SDK 37.
3. Clone the repository and, from the root, download packages:

```bash
flutter pub get
```

The app does not read environment variables. Do not commit `.env` files, `key.properties`, or keystores (`.jks`, `.keystore`). Those names are gitignored.

## Branch

Branch off `main`. Use a short name that says what the change does, for example `voice-chinese-labels` or `log-notify-bytes`.

## Test

Before you open a pull request, run the same checks the workflow runs:

```bash
flutter analyze
flutter test
```

`flutter test` is 33 tests: protocol parsing, joystick mapping, voice phrases, the drive loop, and control-screen layout. Drive-loop tests use `fake_async` so the 50 ms repeat does not wait on a real clock.

If you changed `assets/protocol.json`, `flutter test` must still pass. The file has to define `stop`. Leave `"placeholder": true` unless the bytes were captured from Rapidpower.

If you changed the control screen, also run the app and tap **Try demo**, or say in the pull request which layout you could not run. `flutter build apk --release` matches CI when you need an installable build. That APK is signed with the debug key.

## Pull requests

Open a pull request against `main` and fill in [`.github/PULL_REQUEST_TEMPLATE.md`](.github/PULL_REQUEST_TEMPLATE.md).

Codex does a first-pass review of every pull request before the maintainer does. That pass should look hardest at two places:

- The drive loop in `lib/control/drive_controller.dart`. Releasing the joystick, or an unrecognised voice phrase, must send one stop packet. A dropped link must cancel the repeat and send nothing else. A trick must cancel the repeat and send the trick once, with no stop packet before it.
- `assets/protocol.json`. It must still define `stop`. `placeholder` must stay `true` until the bytes are really from Rapidpower. A change that only renames an action has to stay in sync with `RobotAction` in `lib/protocol/robot_action.dart`.

The maintainer reviews after that pass.

## Reporting bugs and ideas

Use the issue templates for a bug or a feature request. For a security report, follow [SECURITY.md](SECURITY.md) and do not open a public issue.
