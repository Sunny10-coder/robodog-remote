import 'dart:async';

enum LinkStatus { disconnected, connecting, connected }

/// One way of talking to the robot. The app only ever uses this interface,
/// so a later ESP32 add-on or a test fake is just another implementation.
abstract class RobotLink {
  Stream<LinkStatus> get status;
  LinkStatus get currentStatus;

  /// Bytes the robot sends back (battery, state), if it sends any.
  Stream<List<int>> get incoming;

  /// A short name for the screen, such as the robot's Bluetooth name.
  String get displayName;

  Future<void> connect();
  Future<void> send(List<int> bytes);
  Future<void> disconnect();
}
