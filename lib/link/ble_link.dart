import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../protocol/protocol_config.dart';
import 'robot_link.dart';

/// Talks to the robot over Bluetooth Low Energy.
class BleLink implements RobotLink {
  BleLink(this.device, this.config);

  final BluetoothDevice device;
  final ProtocolConfig config;

  final _status = StreamController<LinkStatus>.broadcast();
  final _incoming = StreamController<List<int>>.broadcast();
  LinkStatus _current = LinkStatus.disconnected;
  BluetoothCharacteristic? _write;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _notifySub;

  @override
  Stream<LinkStatus> get status => _status.stream;

  @override
  LinkStatus get currentStatus => _current;

  @override
  Stream<List<int>> get incoming => _incoming.stream;

  @override
  String get displayName => device.platformName.isNotEmpty
      ? device.platformName
      : device.remoteId.str;

  void _set(LinkStatus s) {
    if (_current == s) return;
    _current = s;
    _status.add(s);
  }

  @override
  Future<void> connect() async {
    _set(LinkStatus.connecting);
    try {
      // Personal use: License.nonprofit. Selling the app needs a commercial
      // FlutterBluePlus licence.
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 15),
        mtu: null,
      );
      _connSub = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _write = null;
          _set(LinkStatus.disconnected);
        }
      });

      final services = await device.discoverServices();
      _write = _find(
        services,
        config.serviceUuid,
        config.writeCharacteristicUuid,
      );
      if (_write == null) {
        throw StateError(
          'Write characteristic ${config.writeCharacteristicUuid} not found. '
          'Check serviceUuid and writeCharacteristicUuid in protocol.json.',
        );
      }

      if (config.notifyCharacteristicUuid.isNotEmpty) {
        final notify = _find(
          services,
          config.serviceUuid,
          config.notifyCharacteristicUuid,
        );
        if (notify != null && notify.properties.notify) {
          await notify.setNotifyValue(true);
          _notifySub = notify.onValueReceived.listen(_incoming.add);
        }
      }
      _set(LinkStatus.connected);
    } catch (_) {
      await disconnect();
      rethrow;
    }
  }

  static BluetoothCharacteristic? _find(
    List<BluetoothService> services,
    String serviceUuid,
    String characteristicUuid,
  ) {
    final wantChar = Guid(characteristicUuid);
    for (final s in services) {
      if (serviceUuid.isNotEmpty && s.uuid != Guid(serviceUuid)) continue;
      for (final c in s.characteristics) {
        if (c.uuid == wantChar) return c;
      }
    }
    return null;
  }

  @override
  Future<void> send(List<int> bytes) async {
    final c = _write;
    if (c == null || _current != LinkStatus.connected) {
      throw StateError('Not connected');
    }
    final noResponse =
        config.writeWithoutResponse && c.properties.writeWithoutResponse;
    await c.write(bytes, withoutResponse: noResponse);
  }

  @override
  Future<void> disconnect() async {
    await _notifySub?.cancel();
    await _connSub?.cancel();
    _notifySub = null;
    _connSub = null;
    _write = null;
    try {
      await device.disconnect();
    } catch (_) {
      // Already gone.
    }
    _set(LinkStatus.disconnected);
  }
}
