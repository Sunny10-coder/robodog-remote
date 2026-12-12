import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robodog_remote/control/drive_controller.dart';
import 'package:robodog_remote/link/demo_link.dart';
import 'package:robodog_remote/protocol/protocol_config.dart';
import 'package:robodog_remote/protocol/robot_action.dart';

ProtocolConfig _config({bool withBack = true}) =>
    ProtocolConfig.fromJsonString('''
{
  "repeatIntervalMs": 50,
  "commands": {
    "stop": "00", "forward": "01", ${withBack ? '"back": "02",' : ''}
    "turnLeft": "03", "turnRight": "04", "sit": "10"
  }
}''');

void main() {
  test('movement repeats while held, then stop is sent once on release', () {
    fakeAsync((async) {
      final link = DemoLink();
      link.connect();
      final drive = DriveController(link, _config());
      async.flushMicrotasks();

      drive.setMovement(RobotAction.forward);
      async.elapse(const Duration(milliseconds: 210));
      final forwards = link.sent.where((p) => p.first == 0x01).length;
      expect(forwards, 5); // first send + 4 repeats at 50 ms

      drive.setMovement(null);
      async.elapse(const Duration(milliseconds: 200));
      expect(link.sent.last, [0x00]);
      expect(link.sent.where((p) => p.first == 0x01).length, forwards);

      // Resting joystick sends no repeated stops.
      final count = link.sent.length;
      drive.setMovement(null);
      async.flushMicrotasks();
      expect(link.sent.length, count);
    });
  });

  test('a trick ends movement and is sent once', () {
    fakeAsync((async) {
      final link = DemoLink();
      link.connect();
      final drive = DriveController(link, _config());
      drive.setMovement(RobotAction.turnLeft);
      async.elapse(const Duration(milliseconds: 60));
      drive.trigger(RobotAction.sit);
      async.elapse(const Duration(milliseconds: 300));
      expect(link.sent.last, [0x10]);
      expect(drive.currentMovement, isNull);
    });
  });

  test('a dropped connection stops the repeat', () {
    fakeAsync((async) {
      final link = DemoLink();
      link.connect();
      final drive = DriveController(link, _config());
      async.flushMicrotasks();
      drive.setMovement(RobotAction.forward);
      async.elapse(const Duration(milliseconds: 60));
      link.simulateDrop();
      async.flushMicrotasks();
      final count = link.sent.length;
      async.elapse(const Duration(milliseconds: 500));
      expect(link.sent.length, count);
      expect(drive.currentMovement, isNull);
    });
  });

  test('back without a back command is treated as stop', () {
    fakeAsync((async) {
      final link = DemoLink();
      link.connect();
      final drive = DriveController(link, _config(withBack: false));
      drive.setMovement(RobotAction.forward);
      async.elapse(const Duration(milliseconds: 10));
      drive.setMovement(RobotAction.back);
      async.elapse(const Duration(milliseconds: 200));
      expect(link.sent.last, [0x00]);
    });
  });

  test('nothing is sent while disconnected', () {
    fakeAsync((async) {
      final link = DemoLink();
      final drive = DriveController(link, _config());
      drive.setMovement(RobotAction.forward);
      drive.trigger(RobotAction.sit);
      async.elapse(const Duration(milliseconds: 200));
      expect(link.sent, isEmpty);
    });
  });
}
