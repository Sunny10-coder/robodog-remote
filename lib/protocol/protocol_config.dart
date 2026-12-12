import 'dart:convert';

import 'robot_action.dart';

/// The robot's Bluetooth protocol, loaded from `assets/protocol.json`.
///
/// Keeping it in a JSON file means you can paste in the bytes you record
/// without touching any Dart code.
class ProtocolConfig {
  ProtocolConfig({
    required this.isPlaceholder,
    required this.deviceNameKeywords,
    required this.serviceUuid,
    required this.writeCharacteristicUuid,
    required this.notifyCharacteristicUuid,
    required this.writeWithoutResponse,
    required this.repeatInterval,
    required this.commands,
  });

  final bool isPlaceholder;
  final List<String> deviceNameKeywords;
  final String serviceUuid;
  final String writeCharacteristicUuid;

  /// Empty when the robot sends nothing back.
  final String notifyCharacteristicUuid;
  final bool writeWithoutResponse;
  final Duration repeatInterval;
  final Map<RobotAction, List<int>> commands;

  bool supports(RobotAction action) => commands.containsKey(action);

  List<int> bytesFor(RobotAction action) {
    final bytes = commands[action];
    if (bytes == null) {
      throw StateError('No bytes for "${action.name}" in protocol.json');
    }
    return bytes;
  }

  factory ProtocolConfig.fromJsonString(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    final rawCommands = (map['commands'] as Map<String, dynamic>? ?? {});
    final commands = <RobotAction, List<int>>{};
    rawCommands.forEach((key, value) {
      final action = RobotAction.fromKey(key);
      if (action == null) {
        throw FormatException('Unknown action "$key" in protocol.json');
      }
      commands[action] = parseHex(value as String);
    });
    if (!commands.containsKey(RobotAction.stop)) {
      throw const FormatException('protocol.json must define "stop"');
    }
    final interval = (map['repeatIntervalMs'] as num?)?.toInt() ?? 50;
    if (interval < 10) {
      throw const FormatException('repeatIntervalMs must be 10 or more');
    }
    return ProtocolConfig(
      isPlaceholder: map['placeholder'] as bool? ?? false,
      deviceNameKeywords: List<String>.from(
        map['deviceNameKeywords'] as List<dynamic>? ?? const [],
      ),
      serviceUuid: (map['serviceUuid'] as String? ?? '').trim(),
      writeCharacteristicUuid: (map['writeCharacteristicUuid'] as String? ?? '')
          .trim(),
      notifyCharacteristicUuid:
          (map['notifyCharacteristicUuid'] as String? ?? '').trim(),
      writeWithoutResponse: map['writeWithoutResponse'] as bool? ?? true,
      repeatInterval: Duration(milliseconds: interval),
      commands: commands,
    );
  }
}

/// Parses "AA 01 0f 55", "AA:01:0F:55", "aa010f55" or "0xAA 0x01" into bytes.
List<int> parseHex(String input) {
  final cleaned = input
      .replaceAll(RegExp(r'0x', caseSensitive: false), '')
      .replaceAll(RegExp(r'[\s:,\-]'), '');
  if (cleaned.isEmpty || cleaned.length.isOdd) {
    throw FormatException('Bad hex string: "$input"');
  }
  final bytes = <int>[];
  for (var i = 0; i < cleaned.length; i += 2) {
    final value = int.tryParse(cleaned.substring(i, i + 2), radix: 16);
    if (value == null) throw FormatException('Bad hex string: "$input"');
    bytes.add(value);
  }
  return bytes;
}

String toHex(List<int> bytes) => bytes
    .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');
