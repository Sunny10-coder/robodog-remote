# Robodog Remote

A Flutter app that controls the Rapidpower Bluetooth robot dog: a joystick,
a big STOP button, every trick from the Rapidpower app, and voice commands.

**Status:** the app is complete, but the Bluetooth commands in
`assets/protocol.json` are **placeholders**. Until you replace them with the
bytes Rapidpower really sends, the robot won't respond. Everything else
(scanning, connecting, sending, repeating, stopping, voice) is done and tested.

## Get the APK without installing Flutter

The project includes a GitHub Actions workflow
(`.github/workflows/build-apk.yml`). Push the project to a GitHub repository
and GitHub builds the APK on every push to `main` (or from the Actions tab →
Build Android APK → Run workflow). Download it from the finished run under
**Artifacts → robodog-remote-apk**, unzip, copy `app-release.apk` to your
phone and open it (allow "Install unknown apps" for your file manager once).

The APK is signed with a debug key, which is fine for your own phone. Add a
proper signing key before giving it to anyone else.

## Run it

```
flutter pub get
flutter test          # 33 tests: protocol parsing, joystick, voice, drive loop, layout
flutter run           # with your phone plugged in (USB debugging on)
```

Tap **Try demo** on the first screen to use the app without the robot. The log
at the bottom shows every packet it would send.

## Fill in the protocol (one evening)

1. Get Rapidpower running on an Android device (see the plan doc, section 2).
2. On that device: Developer options → **Enable Bluetooth HCI snoop log** → turn
   Bluetooth off and on.
3. Open Rapidpower, connect to the robot, and press each button **three times
   with a pause**, in this order: stop, forward, back (if it has one), turn
   left, turn right, swim, then each trick left to right, top to bottom.
4. `adb bugreport` → unzip → open `btsnoop_hci.log` in Wireshark → filter
   `btatt.opcode == 0x52 || btatt.opcode == 0x12`. Each press is a write.
5. Note the **handle's service and characteristic UUID** (or read them in the
   free nRF Connect app) and the **value bytes** for each button.
6. Edit `assets/protocol.json`:
   - `serviceUuid`, `writeCharacteristicUuid`: from step 5.
   - `notifyCharacteristicUuid`: only if the robot sends data back; else `""`.
   - `commands`: paste each button's bytes, e.g. `"sit": "A5 5A 03 01 FF"`.
   - Delete `"back"` if the robot has no reverse; the joystick then ignores
     pulling down.
   - `repeatIntervalMs`: if Rapidpower repeats a move while held, copy the gap
     between repeats you see in Wireshark (often 20–100 ms).
   - `deviceNameKeywords`: part of the robot's Bluetooth name, e.g. `["RP"]`,
     so the scan shows only robots.
   - Set `"placeholder": false`.
7. `flutter run` again. Test forward, then STOP, before anything else.

Shortcut: open the Rapidpower APK in jadx-gui and search for
`writeCharacteristic` or `UUID`; the command table is often in plain view.

## How it's built

```
lib/
  main.dart                     loads protocol.json, theme
  protocol/robot_action.dart    every action, English + Chinese label
  protocol/protocol_config.dart reads protocol.json, hex parsing
  link/robot_link.dart          interface: connect, send, status
  link/ble_link.dart            Bluetooth LE (flutter_blue_plus)
  link/demo_link.dart           fake robot for demo mode and tests
  control/drive_controller.dart repeats moves while held, stop on release,
                                stops on disconnect, no overlapping writes
  control/joystick_mapper.dart  joystick position -> forward/back/left/right
  voice/voice_parser.dart       "sit down", "go back", "stop" -> action
  ui/connect_screen.dart        permissions, scan, connect, demo
  ui/control_screen.dart        joystick, STOP, trick grid, voice, log
  ui/joystick.dart              thumb joystick widget
```

Safety: releasing the joystick, losing the connection, tapping a trick or
saying anything unrecognised all stop the robot. A spoken move ("forward")
runs for 1.5 seconds, then stops by itself.

Voice phrases include: stop, sit, lie down, push ups, flip, kung fu, patrol,
hello, cute, shoot, bless, pee, swim, AI, back, left, right, forward / come.
Add your own (Malayalam or Hindi words work if your phone's speech
recogniser returns them in Latin letters) in `voice/voice_parser.dart`.

## Adding an ESP32 add-on later

Write `link/esp32_link.dart` implementing `RobotLink`. Nothing else changes.

## Licences

flutter_blue_plus is free for personal use (`License.nonprofit` in
`ble_link.dart`). If you ever sell this app, it needs a commercial licence
from its author.

## Not yet checked

- No APK was built on my machine (the Android SDK download is blocked
  there). The GitHub workflow builds it; the first run confirms the Android
  build.
- Not tried with the real robot, since the protocol isn't recorded yet.
