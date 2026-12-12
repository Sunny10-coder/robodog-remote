import 'dart:math' as math;

import '../protocol/robot_action.dart';

/// Turns a joystick position into a movement action.
///
/// [dx] and [dy] run from -1 to 1; [dy] is negative when pushed up.
/// Returns null inside the dead zone, meaning "stop".
RobotAction? actionForJoystick(
  double dx,
  double dy, {
  double deadZone = 0.3,
  bool supportsBack = true,
}) {
  final distance = math.sqrt(dx * dx + dy * dy);
  if (distance < deadZone) return null;
  if (dy.abs() >= dx.abs()) {
    if (dy < 0) return RobotAction.forward;
    return supportsBack ? RobotAction.back : null;
  }
  return dx < 0 ? RobotAction.turnLeft : RobotAction.turnRight;
}
