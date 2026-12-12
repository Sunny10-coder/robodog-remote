import 'package:flutter_test/flutter_test.dart';
import 'package:robodog_remote/control/joystick_mapper.dart';
import 'package:robodog_remote/protocol/robot_action.dart';

void main() {
  test('dead zone means stop', () {
    expect(actionForJoystick(0, 0), isNull);
    expect(actionForJoystick(0.1, -0.2), isNull);
  });

  test('four directions', () {
    expect(actionForJoystick(0, -1), RobotAction.forward);
    expect(actionForJoystick(0, 1), RobotAction.back);
    expect(actionForJoystick(-1, 0), RobotAction.turnLeft);
    expect(actionForJoystick(1, 0), RobotAction.turnRight);
    expect(actionForJoystick(0.4, -0.9), RobotAction.forward);
    expect(actionForJoystick(0.9, -0.4), RobotAction.turnRight);
  });

  test('pulling back does nothing when the robot has no back command', () {
    expect(actionForJoystick(0, 1, supportsBack: false), isNull);
  });
}
