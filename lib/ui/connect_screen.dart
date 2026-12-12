import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../link/ble_link.dart';
import '../link/demo_link.dart';
import '../link/robot_link.dart';
import '../protocol/protocol_config.dart';
import 'control_screen.dart';

/// Finds the robot over Bluetooth and connects to it.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key, required this.config});

  final ProtocolConfig config;

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  List<ScanResult> _results = [];
  StreamSubscription<List<ScanResult>>? _scanSub;
  bool _scanning = false;
  String? _message;
  String? _connectingId;

  @override
  void dispose() {
    _scanSub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  Future<bool> _ensurePermissions() async {
    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse, // only used on Android 11 and older
      ].request();
      final scan = statuses[Permission.bluetoothScan];
      final connect = statuses[Permission.bluetoothConnect];
      return (scan?.isGranted ?? false) && (connect?.isGranted ?? false);
    }
    final ble = await Permission.bluetooth.request();
    return ble.isGranted;
  }

  Future<void> _scan() async {
    setState(() {
      _message = null;
      _results = [];
    });
    if (!await _ensurePermissions()) {
      setState(
        () => _message = 'Bluetooth permission is off. Turn it on in Settings, then scan again.',
      );
      return;
    }
    if (await FlutterBluePlus.isSupported == false) {
      setState(() => _message = 'This phone has no Bluetooth Low Energy.');
      return;
    }
    final adapter = await FlutterBluePlus.adapterState
        .where((s) => s != BluetoothAdapterState.unknown)
        .first
        .timeout(
          const Duration(seconds: 3),
          onTimeout: () => BluetoothAdapterState.unknown,
        );
    if (adapter != BluetoothAdapterState.on) {
      setState(() => _message = 'Turn Bluetooth on, then scan again.');
      return;
    }

    await _scanSub?.cancel();
    _scanSub = FlutterBluePlus.scanResults.listen((r) {
      final sorted = [...r]..sort((a, b) => b.rssi.compareTo(a.rssi));
      setState(() => _results = sorted);
    }, onError: (Object e) => setState(() => _message = 'Scan failed: $e'));
    setState(() => _scanning = true);
    try {
      await FlutterBluePlus.startScan(
        withKeywords: widget.config.deviceNameKeywords,
        timeout: const Duration(seconds: 10),
      );
      await FlutterBluePlus.isScanning.where((s) => !s).first;
    } catch (e) {
      setState(() => _message = 'Scan failed: $e');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _open(RobotLink link, {String? id}) async {
    await FlutterBluePlus.stopScan();
    setState(() {
      _connectingId = id;
      _message = null;
    });
    try {
      await link.connect();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ControlScreen(link: link, config: widget.config),
        ),
      );
      await link.disconnect();
    } catch (e) {
      if (mounted) setState(() => _message = 'Could not connect: $e');
    } finally {
      if (mounted) setState(() => _connectingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connect to robot dog')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Turn the robot on, keep it close, and close the Rapidpower app '
              'so it releases the robot. Then scan.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _message!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      _scanning ? 'Scanning…' : 'No devices yet. Tap Scan.',
                    ),
                  )
                : ListView.separated(
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final r = _results[i];
                      final name = r.advertisementData.advName.isNotEmpty
                          ? r.advertisementData.advName
                          : r.device.platformName;
                      final id = r.device.remoteId.str;
                      return ListTile(
                        title: Text(name.isEmpty ? '(no name)' : name),
                        subtitle: Text('$id · ${r.rssi} dBm'),
                        trailing: _connectingId == id
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.chevron_right),
                        onTap: _connectingId != null
                            ? null
                            : () => _open(
                                BleLink(r.device, widget.config),
                                id: id,
                              ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _scanning ? null : _scan,
                      icon: const Icon(Icons.bluetooth_searching),
                      label: Text(_scanning ? 'Scanning…' : 'Scan'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _connectingId != null
                        ? null
                        : () => _open(DemoLink(), id: 'demo'),
                    child: const Text('Try demo'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
