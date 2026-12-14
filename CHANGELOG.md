# Changelog

## 1.0.0 — 2026-12-12

First published state of the app. `pubspec.yaml` says `1.0.0+1`.

Robodog Remote is a Flutter remote for a Rapidpower Bluetooth Low Energy robot dog.

- Connect screen scans for nearby BLE devices, optionally filtered by `deviceNameKeywords`, and can open a demo robot with no hardware.
- Control screen: joystick, STOP, trick buttons with English and Chinese labels, speech-to-text commands, and a log of packets the app sends.
- Movement is repeated while the joystick is held (`repeatIntervalMs` in `assets/protocol.json`). Release, the STOP button, and an unrecognised spoken phrase send one stop packet. A trick cancels the repeat and sends that trick once. A dropped connection cancels the repeat and sends nothing else. A spoken move lasts 1.5 seconds, then stop is sent.
- Command bytes and GATT UUIDs are loaded from `assets/protocol.json`. The file shipped here is still marked `"placeholder": true`, so a real robot will not follow these bytes until they are replaced.
- Tests cover hex parsing, the drive loop, joystick mapping, voice phrases, and control-screen layout.
- GitHub Actions (`.github/workflows/build-apk.yml`) runs `flutter analyze`, `flutter test`, and `flutter build apk --release`, then uploads the APK. The release build is signed with the debug key.
