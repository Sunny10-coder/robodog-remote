import 'dart:async';

import 'robot_link.dart';

/// Pretends to be the robot. Lets you try the app with no robot nearby,
/// and is what the tests drive.
class DemoLink implements RobotLink {
  final _status = StreamController<LinkStatus>.broadcast();
  final _incoming = StreamController<List<int>>.broadcast();
  LinkStatus _current = LinkStatus.disconnected;

  /// Every packet "sent", oldest first.
  final List<List<int>> sent = [];

  @override
  Stream<LinkStatus> get status => _status.stream;

  @override
  LinkStatus get currentStatus => _current;

  @override
  Stream<List<int>> get incoming => _incoming.stream;

  @override
  String get displayName => 'Demo robot';

  void _set(LinkStatus s) {
    _current = s;
    _status.add(s);
  }

  @override
  Future<void> connect() async {
    _set(LinkStatus.connecting);
    _set(LinkStatus.connected);
  }

  @override
  Future<void> send(List<int> bytes) async {
    if (_current != LinkStatus.connected) {
      throw StateError('Not connected');
    }
    sent.add(List<int>.unmodifiable(bytes));
  }

  @override
  Future<void> disconnect() async => _set(LinkStatus.disconnected);

  /// Simulates the robot dropping the connection.
  void simulateDrop() => _set(LinkStatus.disconnected);
}
