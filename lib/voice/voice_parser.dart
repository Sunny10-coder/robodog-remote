import '../protocol/robot_action.dart';

/// Maps a spoken phrase to an action. Checked top to bottom, so "stop" wins
/// over everything and "sit down" means sit, not lie down.
const List<(RobotAction, List<String>)> _phrases = [
  (RobotAction.stop, ['stop', 'halt', 'freeze', 'wait', 'stay']),
  (RobotAction.sit, ['sit']),
  (RobotAction.lieDown, ['lie down', 'lay down', 'lie', 'down']),
  (
    RobotAction.pushUps,
    ['push up', 'push ups', 'pushup', 'pushups', 'exercise'],
  ),
  (RobotAction.somersault, ['somersault', 'flip', 'roll']),
  (RobotAction.kungFu, ['kung fu', 'kungfu', 'fight', 'karate']),
  (RobotAction.patrol, ['patrol', 'guard']),
  (RobotAction.greet, ['hello', 'hi', 'greet', 'say hi', 'shake']),
  (RobotAction.actCute, ['cute', 'beg']),
  (RobotAction.shoot, ['shoot', 'fire']),
  (RobotAction.bless, ['bless', 'pray']),
  (RobotAction.pee, ['pee', 'toilet']),
  (RobotAction.swim, ['swim']),
  (RobotAction.ai, ['ai', 'smart mode']),
  (RobotAction.back, ['back', 'backward', 'backwards', 'reverse']),
  (RobotAction.turnLeft, ['left']),
  (RobotAction.turnRight, ['right']),
  (RobotAction.forward, ['forward', 'go', 'come', 'ahead', 'walk', 'move']),
];

RobotAction? actionForPhrase(String phrase) {
  final text = ' ${phrase.toLowerCase().replaceAll(RegExp(r"[^a-z\s]"), ' ')} '
      .replaceAll(RegExp(r'\s+'), ' ');
  for (final (action, words) in _phrases) {
    for (final w in words) {
      if (text.contains(' $w ')) return action;
    }
  }
  return null;
}
