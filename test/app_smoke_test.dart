import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:robodog_remote/link/demo_link.dart';
import 'package:robodog_remote/protocol/protocol_config.dart';
import 'package:robodog_remote/protocol/robot_action.dart';
import 'package:robodog_remote/ui/control_screen.dart';

void main() {
  for (final (name, size) in [
    ('landscape phone', const Size(2400, 1080)),
    ('portrait phone', const Size(1080, 2400)),
    ('smallest landscape phone, 568 x 320', const Size(1704, 960)),
  ]) {
    testWidgets(
      '$name: control screen lays out and sends through the demo link',
      (tester) async {
        final config = ProtocolConfig.fromJsonString(
          File('assets/protocol.json').readAsStringSync(),
        );
        final link = DemoLink();
        await link.connect();
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            home: ControlScreen(link: link, config: config),
          ),
        );
        expect(find.textContaining('placeholders'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Sit'));
        await tester.pump();
        expect(link.sent.last, config.bytesFor(RobotAction.sit));

        await tester.tap(find.text('STOP'));
        await tester.pump();
        expect(link.sent.last, config.bytesFor(RobotAction.stop));
        expect(find.textContaining('Sit: AA 02 01 55'), findsOneWidget);
      },
    );
  }
}
