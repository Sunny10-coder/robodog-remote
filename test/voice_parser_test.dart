import 'package:flutter_test/flutter_test.dart';
import 'package:robodog_remote/protocol/robot_action.dart';
import 'package:robodog_remote/voice/voice_parser.dart';

void main() {
  final cases = <String, RobotAction?>{
    'Stop!': RobotAction.stop,
    'stop going forward': RobotAction.stop,
    'sit down': RobotAction.sit,
    'lie down': RobotAction.lieDown,
    'go back': RobotAction.back,
    'go forward': RobotAction.forward,
    'come here': RobotAction.forward,
    'turn left': RobotAction.turnLeft,
    'turn right please': RobotAction.turnRight,
    'say hi': RobotAction.greet,
    'do some push-ups': RobotAction.pushUps,
    'kung fu': RobotAction.kungFu,
    'do a flip': RobotAction.somersault,
    'patrol the house': RobotAction.patrol,
    'what time is it': null,
    'hit the ball': null, // "hi" must not match inside "hit"
  };
  cases.forEach((phrase, expected) {
    test('"$phrase"', () => expect(actionForPhrase(phrase), expected));
  });
}
