/// Every action the Rapidpower app offers, in the order its screen shows them.
enum RobotAction {
  // Movement: repeated while held, followed by [stop] on release.
  forward('Forward', '前进', isMovement: true),
  back('Back', '后退', isMovement: true),
  turnLeft('Turn left', '左转', isMovement: true),
  turnRight('Turn right', '右转', isMovement: true),
  stop('Stop', '停止'),
  swim('Swim', '游泳'),
  // Tricks: sent once per tap.
  sit('Sit', '坐下'),
  greet('Greet', '问好'),
  lieDown('Lie down', '趴下'),
  actCute('Act cute', '撒娇'),
  shoot('Shoot', '发射'),
  bless('Bless', '祝福'),
  ai('AI', 'AI'),
  pee('Pee', '撒尿'),
  somersault('Somersault', '翻跟斗'),
  patrol('Patrol', '巡逻'),
  kungFu('Kung fu', '功夫'),
  pushUps('Push-ups', '俯卧撑');

  const RobotAction(this.label, this.chineseLabel, {this.isMovement = false});

  final String label;
  final String chineseLabel;
  final bool isMovement;

  static const List<RobotAction> tricks = [
    sit,
    greet,
    lieDown,
    actCute,
    shoot,
    bless,
    ai,
    pee,
    somersault,
    patrol,
    kungFu,
    pushUps,
    swim,
  ];

  static RobotAction? fromKey(String key) {
    for (final a in values) {
      if (a.name == key) return a;
    }
    return null;
  }
}
