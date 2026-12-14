# Robodog Remote

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Build Android APK](https://github.com/Sunny10-coder/robodog-remote/actions/workflows/build-apk.yml/badge.svg)](https://github.com/Sunny10-coder/robodog-remote/actions/workflows/build-apk.yml)

A phone remote for a Rapidpower Bluetooth robot dog. It is for someone who has that robot and wants to drive it from their own phone: scan, connect over Bluetooth Low Energy, then use a joystick, a large STOP button, the trick buttons from the Rapidpower app, and spoken commands.

**Try demo** on the first screen runs the same control screen with no robot nearby. The log shows every packet the app would send.

The bytes in [`assets/protocol.json`](assets/protocol.json) are still placeholders (`"placeholder": true`). Until those are replaced with the bytes Rapidpower really writes, a real robot will not respond. Scanning, connecting, repeating a move while it is held, stopping, and voice are implemented and covered by tests.

## Features

- Scans for Bluetooth Low Energy devices for 10 seconds, sorts them by signal strength, and connects to the one you pick. `deviceNameKeywords` in `protocol.json` can limit the list to names that contain those words. The copy in the repo leaves that list empty.
- On Android, asks for Bluetooth scan and connect permission, and also for location. The manifest declares fine location only through Android 11 (`maxSdkVersion` 30). Bluetooth scan and connect are declared for Android 12 and later.
- Writes each action's bytes to the characteristic named in `protocol.json`, with or without a GATT response. If `notifyCharacteristicUuid` is set and that characteristic supports notify, the link subscribes. The control screen does not show those incoming bytes yet.
- Joystick with a dead zone of 0.3. Up is forward, down is back, left and right turn. If the protocol has no `back` command, pulling down does not send a move.
- Repeats the current move every `repeatIntervalMs` (default 50, minimum 10) while the joystick is held, then sends stop on release. A write still in flight is not overlapped; that tick is skipped.
- STOP button, and a trick grid for each trick the protocol defines. Buttons are labelled in English and Chinese.
- Voice commands through the phone's speech recogniser. Listening lasts up to 6 seconds, or 2 seconds of silence. A spoken move runs for 1.5 seconds and then stops. An unrecognised phrase sends stop. "stop" is matched before other phrases, so "sit down" is sit and "stop going forward" is stop.
- Demo mode, using the same `DemoLink` the tests use.
- Dark theme (teal seed) and separate portrait and landscape layouts.
- A banner on the control screen while `protocol.json` is still marked as a placeholder.

Releasing the joystick sends one stop packet and ends the repeat. The STOP button, the word "stop", and an unrecognised phrase do the same. Tapping a trick ends the repeat and sends that trick once, with no stop packet before it. A dropped connection ends the repeat and sends nothing further, because the link is already down. Whether the robot then stops on its own has not been tried: the command bytes are still placeholders, and the repeat exists because many of these toys keep moving only while commands keep arriving.

## Tech stack

- Flutter and Dart (`sdk: ^3.14.3` in `pubspec.yaml`). App version `1.0.0+1`. Material widgets are imported from `material_ui` (`^1.1.0`).
- `flutter_blue_plus` (`^2.3.16`) for Bluetooth Low Energy, connected with `License.nonprofit`.
- `permission_handler` (`^13.1.1`) for the runtime permission requests.
- `speech_to_text` (`^7.5.0`) for voice commands.
- Android app id `com.sabi.robodog_remote`, Kotlin, Java 17, compile SDK 37. The release build type is signed with the debug key (`android/app/build.gradle.kts`).
- iOS runner in `ios/`, with Bluetooth, microphone, and speech usage strings in `ios/Runner/Info.plist`. There is no `ios/Podfile` in the repo. `ios/RunnerTests/RunnerTests.swift` is the untouched Swift Testing template.
- Tests use `flutter_test` and `fake_async`. Lints come from `flutter_lints`, configured in `analysis_options.yaml`.
- GitHub Actions workflow [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml): on every push to `main`, and when started by hand.

## Prerequisites

- Flutter stable **3.50.3** (the version the workflow installs) so the Dart SDK satisfies `^3.14.3`.
- To build an APK or run on a phone: Android SDK with compile SDK 37, and JDK 17.
- A phone with Bluetooth Low Energy, if you want to reach a real robot. Demo mode does not need one.
- The Rapidpower robot, and command bytes captured from the Rapidpower app, before a real robot will move.

## Install, build, and run

From the repository root, the same commands the workflow runs:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

On a phone with USB debugging:

```bash
flutter run
```

`flutter test` runs the 33 tests under `test/`: hex and `protocol.json` parsing, joystick mapping, voice phrases, the drive loop (including the repeat timer), and the control screen on three phone sizes.

The release APK is `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the debug key, which is enough to install on your own phone. Add your own signing key before you give that APK to anyone else.

### APK from GitHub Actions, without installing Flutter

Push to `main`, or open the Actions tab, choose **Build Android APK**, and run the workflow. Download **Artifacts → robodog-remote-apk**, unzip it, and copy `app-release.apk` to the phone. Allow "Install unknown apps" for the file manager once. Artifacts are kept for 30 days.

## Usage

1. Turn the robot on, keep it close, and close the Rapidpower app so it releases the robot.
2. Open Robodog Remote and tap **Scan**. Each row shows the advertised name (or "(no name)"), the device id, and signal strength in dBm.
3. Or tap **Try demo**. Nothing is sent over the radio. The log at the bottom lists each packet as `Action: AA 01 …`.
4. Drag the joystick to move. Release it, or tap **STOP**, to stop.
5. Tap a trick once. The grid shows the tricks `protocol.json` defines, in this order when all of them are present: sit, greet, lie down, act cute, shoot, bless, AI, pee, somersault, patrol, kung fu, push-ups, swim.
6. Tap the microphone and speak. The words that were recognised are shown above the log.

Phrases live in `lib/voice/voice_parser.dart`. They include stop, halt, freeze, sit, lie down, push-ups, somersault, flip, kung fu, patrol, hello, cute, shoot, bless, pee, swim, AI, back, left, right, and forward, come, or go. The matcher keeps only Latin letters, so the Chinese labels on the buttons are not commands. A speech recogniser that returns Malayalam or Hindi in Latin letters can match a phrase you add in that file.

### Fill in the protocol

1. Run the Rapidpower app on an Android device that can connect to the robot.
2. On that device: Developer options → **Enable Bluetooth HCI snoop log** → turn Bluetooth off and on.
3. Open Rapidpower, connect to the robot, and press each button **three times with a pause**, in this order: stop, forward, back (if it has one), turn left, turn right, swim, then each trick left to right, top to bottom.
4. `adb bugreport` → unzip → open `btsnoop_hci.log` in Wireshark → filter `btatt.opcode == 0x52 || btatt.opcode == 0x12`. Each press is a write.
5. Note the handle's service and characteristic UUID (or read them in nRF Connect) and the value bytes for each button.
6. Edit `assets/protocol.json`:
   - `serviceUuid` and `writeCharacteristicUuid`: from step 5.
   - `notifyCharacteristicUuid`: only if the robot sends data back; otherwise leave it `""`.
   - `commands`: paste each button's bytes, for example `"sit": "A5 5A 03 01 FF"`.
   - Delete `"back"` if the robot has no reverse. The joystick then ignores pulling down.
   - `repeatIntervalMs`: if Rapidpower repeats a move while it is held, copy the gap between repeats (often 20–100 ms). Values under 10 are rejected.
   - `deviceNameKeywords`: a fragment of the robot's Bluetooth name, for example `["RP"]`.
   - Set `"placeholder": false`.
7. Run the app again. Test forward, then STOP, before anything else.

Hex can be spaced (`AA 01 0F 55`), colon-separated, `0x`-prefixed, or packed (`aa010f55`). The file must define `stop`. An unknown action name is an error, and the app shows it on a plain screen instead of the connect screen.

Opening the Rapidpower APK in jadx-gui and searching for `writeCharacteristic` or `UUID` often shows the same table without a snoop log.

## How it's built

```
lib/
  main.dart                     loads protocol.json, theme
  protocol/robot_action.dart    every action, English and Chinese label
  protocol/protocol_config.dart reads protocol.json, hex parsing
  link/robot_link.dart          interface: connect, send, status, incoming
  link/ble_link.dart            Bluetooth LE (flutter_blue_plus)
  link/demo_link.dart           fake robot for demo mode and tests
  control/drive_controller.dart repeats moves while held, stop on release,
                                repeat ends on disconnect or a trick,
                                no overlapping writes
  control/joystick_mapper.dart  joystick position -> forward/back/left/right
  voice/voice_parser.dart       "sit down", "go back", "stop" -> action
  ui/connect_screen.dart        permissions, scan, connect, demo
  ui/control_screen.dart        joystick, STOP, trick grid, voice, log
  ui/joystick.dart              thumb joystick widget
assets/protocol.json            UUIDs and command bytes
```

The control screen only talks to `RobotLink`. Another radio is another implementation of that interface.

### ESP32 later

`lib/link/esp32_link.dart` is the intended place for an ESP32 implementation of `RobotLink`. The file is not in the repo. The control screen would not need to change.

## Roadmap

1. Replace the placeholder bytes in `assets/protocol.json` with a capture from Rapidpower, set `"placeholder": false`, and try the robot in this order: forward, then STOP, then one trick.
2. Sign release APKs with a release keystore. The release build type still uses the debug signing config.
3. Show notify bytes on the control screen. `RobotLink.incoming` is already filled by `BleLink`; the screen never reads it.
4. Add `lib/link/esp32_link.dart` implementing `RobotLink`.
5. Add the missing `ios/Podfile` and an iOS build. The workflow only runs `flutter build apk --release`.

## Contributing

Setup, branches, tests, and pull requests are in [CONTRIBUTING.md](CONTRIBUTING.md). Codex does a first-pass review of every pull request before the maintainer does.

## License

[MIT](LICENSE). Copyright (c) 2026 Sabith Salim.

`flutter_blue_plus` is called with `License.nonprofit` in `lib/link/ble_link.dart`. That setting is for personal use. Selling the app needs a commercial license from its author.

## Not yet checked on hardware

A completed run of **Build Android APK** on `main` has analyzed the project, run the tests, and uploaded a debug-signed release APK. The app has not been tried with a real robot, because the protocol bytes are still placeholders.
