import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:robodog_remote/protocol/protocol_config.dart';
import 'package:robodog_remote/protocol/robot_action.dart';

void main() {
  group('parseHex', () {
    test('accepts spaces, colons, 0x and no separators', () {
      expect(parseHex('AA 01 0f 55'), [0xAA, 0x01, 0x0F, 0x55]);
      expect(parseHex('aa:01:0F:55'), [0xAA, 0x01, 0x0F, 0x55]);
      expect(parseHex('0xAA 0x01'), [0xAA, 0x01]);
      expect(parseHex('aa010f55'), [0xAA, 0x01, 0x0F, 0x55]);
    });

    test('rejects odd length and non-hex', () {
      expect(() => parseHex('AA 1'), throwsFormatException);
      expect(() => parseHex('ZZ'), throwsFormatException);
      expect(() => parseHex(''), throwsFormatException);
    });

    test('toHex round-trips', () {
      expect(toHex(parseHex('aa 01 0f')), 'AA 01 0F');
    });
  });

  group('ProtocolConfig', () {
    test('the shipped protocol.json loads and covers every action', () {
      final config = ProtocolConfig.fromJsonString(
        File('assets/protocol.json').readAsStringSync(),
      );
      expect(config.isPlaceholder, isTrue);
      for (final a in RobotAction.values) {
        expect(config.supports(a), isTrue, reason: a.name);
      }
      expect(config.repeatInterval, const Duration(milliseconds: 50));
    });

    test('requires stop and rejects unknown actions', () {
      expect(
        () => ProtocolConfig.fromJsonString('{"commands":{"sit":"01"}}'),
        throwsFormatException,
      );
      expect(
        () => ProtocolConfig.fromJsonString(
          '{"commands":{"stop":"00","fly":"01"}}',
        ),
        throwsFormatException,
      );
    });

    test('an action left out is reported as unsupported', () {
      final c = ProtocolConfig.fromJsonString(
        '{"commands":{"stop":"00","forward":"01"}}',
      );
      expect(c.supports(RobotAction.back), isFalse);
      expect(() => c.bytesFor(RobotAction.back), throwsStateError);
    });
  });
}
