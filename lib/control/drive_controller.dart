import 'dart:async';

import '../link/robot_link.dart';
import '../protocol/protocol_config.dart';
import '../protocol/robot_action.dart';

/// Sends commands to the robot.
///
/// Movement is resent every [ProtocolConfig.repeatInterval] while held,
/// because many toys stop if the commands stop coming. Releasing, a trick,
/// or a dropped connection always ends the repeat, and release sends "stop".
class DriveController {
  DriveController(this.link, this.config) {
    _statusSub = link.status.listen((s) {
      if (s != LinkStatus.connected) _cancelRepeat();
    });
  }

  final RobotLink link;
  final ProtocolConfig config;

  final _log = StreamController<String>.broadcast();
  StreamSubscription<LinkStatus>? _statusSub;
  Timer? _repeat;
  RobotAction? _movement;
  bool _writing = false;

  /// One line per packet sent or error, for the on-screen log.
  Stream<String> get log => _log.stream;

  RobotAction? get currentMovement => _movement;

  /// Starts, changes or (with null) stops movement.
  Future<void> setMovement(RobotAction? action) async {
    if (action != null && !action.isMovement) {
      throw ArgumentError('${action.name} is not a movement');
    }
    if (action != null && !config.supports(action)) action = null;
    if (action == _movement) return;
    _cancelRepeat();
    _movement = action;
    if (action == null) {
      await _send(RobotAction.stop);
      return;
    }
    final moving = action;
    await _send(moving);
    if (_movement != moving) return; // changed while the first write ran
    _repeat = Timer.periodic(config.repeatInterval, (_) {
      if (_writing) return; // skip a tick rather than queue writes
      _send(moving);
    });
  }

  /// Sends a one-off action such as "sit". Ends any movement first.
  Future<void> trigger(RobotAction action) async {
    if (action.isMovement) {
      throw ArgumentError('Use setMovement for ${action.name}');
    }
    if (_movement != null) {
      _cancelRepeat();
      _movement = null;
    }
    if (!config.supports(action)) {
      _log.add('No bytes for ${action.label} in protocol.json');
      return;
    }
    await _send(action);
  }

  /// Emergency stop: ends movement and sends "stop".
  Future<void> stopAll() async {
    _cancelRepeat();
    _movement = null;
    await _send(RobotAction.stop);
  }

  void _cancelRepeat() {
    _repeat?.cancel();
    _repeat = null;
    if (link.currentStatus != LinkStatus.connected) _movement = null;
  }

  Future<void> _send(RobotAction action) async {
    if (link.currentStatus != LinkStatus.connected) return;
    final bytes = config.bytesFor(action);
    _writing = true;
    try {
      await link.send(bytes);
      _log.add('${action.label}: ${toHex(bytes)}');
    } catch (e) {
      _log.add('Send failed (${action.label}): $e');
    } finally {
      _writing = false;
    }
  }

  Future<void> dispose() async {
    _cancelRepeat();
    await _statusSub?.cancel();
    await _log.close();
  }
}
