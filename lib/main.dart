import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'protocol/protocol_config.dart';
import 'ui/connect_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ProtocolConfig? config;
  Object? error;
  try {
    config = ProtocolConfig.fromJsonString(
      await rootBundle.loadString('assets/protocol.json'),
    );
  } catch (e) {
    error = e;
  }
  runApp(RobodogApp(config: config, error: error));
}

/// Dark theme with a teal accent, shared by the app and its tests.
ThemeData robodogTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF14B8A6),
    brightness: Brightness.dark,
  ),
);

class RobodogApp extends StatelessWidget {
  const RobodogApp({super.key, this.config, this.error});

  final ProtocolConfig? config;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Robodog Remote',
      theme: robodogTheme(),
      home: config != null
          ? ConnectScreen(config: config!)
          : Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('protocol.json has a problem:\n$error'),
                ),
              ),
            ),
    );
  }
}
