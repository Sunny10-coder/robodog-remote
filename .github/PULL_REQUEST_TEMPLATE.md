## What changed

## Why

## How to test

- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] If the UI changed: tried **Try demo**, or noted which layout was not run

## Safety

- [ ] Releasing the joystick still sends one stop packet
- [ ] A dropped connection still cancels the repeat and sends nothing else
- [ ] An unrecognised voice phrase still sends stop
- [ ] A trick still cancels the repeat and sends the trick once, with no stop packet before it
- [ ] If `assets/protocol.json` changed: `stop` is still defined, and `placeholder` is still `true` unless these bytes were captured from Rapidpower

## Notes

Screenshots help for UI changes. Do not paste keystores, `key.properties`, or signing passwords.
