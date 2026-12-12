import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../control/drive_controller.dart';
import '../control/joystick_mapper.dart';
import '../link/robot_link.dart';
import '../protocol/protocol_config.dart';
import '../protocol/robot_action.dart';
import '../voice/voice_parser.dart';
import 'joystick.dart';

/// Joystick, stop button, tricks and voice control for a connected robot.
class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key, required this.link, required this.config});

  final RobotLink link;
  final ProtocolConfig config;

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  late final DriveController _drive = DriveController(
    widget.link,
    widget.config,
  );
  final SpeechToText _speech = SpeechToText();
  final List<String> _log = [];
  StreamSubscription<String>? _logSub;
  StreamSubscription<LinkStatus>? _statusSub;
  late LinkStatus _status = widget.link.currentStatus;
  bool _listening = false;
  String _heard = '';
  Timer? _voiceMoveTimer;
  bool _showPlaceholderNote = true;

  /// How long a spoken movement ("forward") lasts before it stops itself.
  static const _voiceMoveDuration = Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();
    _logSub = _drive.log.listen((line) {
      setState(() {
        _log.insert(0, line);
        if (_log.length > 30) _log.removeLast();
      });
    });
    _statusSub = widget.link.status.listen((s) {
      setState(() => _status = s);
      if (s == LinkStatus.disconnected && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Robot disconnected')));
      }
    });
  }

  @override
  void dispose() {
    _voiceMoveTimer?.cancel();
    _speech.stop();
    _logSub?.cancel();
    _statusSub?.cancel();
    _drive.stopAll().whenComplete(_drive.dispose);
    super.dispose();
  }

  void _onJoystick(double dx, double dy) {
    _voiceMoveTimer?.cancel();
    _drive.setMovement(
      actionForJoystick(
        dx,
        dy,
        supportsBack: widget.config.supports(RobotAction.back),
      ),
    );
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    final ok = await _speech.initialize(
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
      onError: (e) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Voice needs microphone and speech permission.'),
        ),
      );
      return;
    }
    setState(() {
      _listening = true;
      _heard = '';
    });
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        partialResults: false,
        listenFor: const Duration(seconds: 6),
        pauseFor: const Duration(seconds: 2),
      ),
      onResult: (r) {
        if (!r.finalResult) return;
        setState(() => _heard = r.recognizedWords);
        _runVoice(r.recognizedWords);
      },
    );
  }

  void _runVoice(String words) {
    final action = actionForPhrase(words);
    if (action == null) {
      _drive.stopAll();
      return;
    }
    _voiceMoveTimer?.cancel();
    if (action == RobotAction.stop) {
      _drive.stopAll();
    } else if (action.isMovement) {
      _drive.setMovement(action);
      _voiceMoveTimer = Timer(
        _voiceMoveDuration,
        () => _drive.setMovement(null),
      );
    } else {
      _drive.trigger(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final connected = _status == LinkStatus.connected;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.link.displayName),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Chip(
              avatar: Icon(
                connected
                    ? Icons.bluetooth_connected
                    : Icons.bluetooth_disabled,
                size: 18,
              ),
              label: Text(switch (_status) {
                LinkStatus.connected => 'Connected',
                LinkStatus.connecting => 'Connecting',
                LinkStatus.disconnected => 'Disconnected',
              }),
            ),
          ),
          IconButton(
            tooltip: _listening ? 'Stop listening' : 'Voice command',
            onPressed: connected ? _toggleVoice : null,
            icon: Icon(_listening ? Icons.mic : Icons.mic_none),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.config.isPlaceholder && _showPlaceholderNote)
              _PlaceholderNote(
                onClose: () => setState(() => _showPlaceholderNote = false),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth > box.maxHeight;
                  const pad = 12.0;
                  const stopHeight = 52.0;
                  const gap = 10.0;
                  final double stickSize = wide
                      ? (box.maxHeight - 2 * pad - stopHeight - gap).clamp(
                          70.0,
                          190.0,
                        )
                      : [
                          190.0,
                          box.maxWidth * 0.55,
                          box.maxHeight * 0.32,
                        ].reduce((a, b) => a < b ? a : b).clamp(70.0, 190.0);
                  final stick = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Joystick(onChanged: _onJoystick, size: stickSize),
                      const SizedBox(height: gap),
                      SizedBox(
                        width: stickSize < 140 ? 140 : stickSize,
                        height: stopHeight,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.error,
                            foregroundColor: scheme.onError,
                          ),
                          onPressed: connected ? _drive.stopAll : null,
                          icon: const Icon(Icons.stop_circle_outlined),
                          label: const Text('STOP'),
                        ),
                      ),
                    ],
                  );
                  final grid = _TrickGrid(
                    enabled: connected,
                    config: widget.config,
                    onTap: (a) {
                      _voiceMoveTimer?.cancel();
                      _drive.trigger(a);
                    },
                  );
                  return Padding(
                    padding: const EdgeInsets.all(pad),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              stick,
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  children: [
                                    Expanded(child: grid),
                                    const SizedBox(height: 8),
                                    _LogPanel(
                                      lines: _log,
                                      heard: _heard,
                                      height: 56,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              stick,
                              const SizedBox(height: 12),
                              Expanded(child: grid),
                              const SizedBox(height: 8),
                              _LogPanel(lines: _log, heard: _heard, height: 88),
                            ],
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderNote extends StatelessWidget {
  const _PlaceholderNote({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Commands are placeholders until you paste the recorded bytes '
                'into assets/protocol.json.',
                style: TextStyle(color: scheme.onTertiaryContainer),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'Hide',
              onPressed: onClose,
              icon: Icon(Icons.close, color: scheme.onTertiaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrickGrid extends StatelessWidget {
  const _TrickGrid({
    required this.enabled,
    required this.config,
    required this.onTap,
  });

  final bool enabled;
  final ProtocolConfig config;
  final void Function(RobotAction) onTap;

  @override
  Widget build(BuildContext context) {
    final tricks = RobotAction.tricks.where((a) => config.supports(a)).toList();
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 130,
        mainAxisExtent: 64,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: tricks.length,
      itemBuilder: (context, i) {
        final a = tricks[i];
        return FilledButton.tonal(
          onPressed: enabled ? () => onTap(a) : null,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(a.label, textAlign: TextAlign.center),
                Text(
                  a.chineseLabel,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LogPanel extends StatelessWidget {
  const _LogPanel({
    required this.lines,
    required this.heard,
    required this.height,
  });

  final List<String> lines;
  final String heard;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontFamily: 'monospace');
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListView(
        children: [
          if (heard.isNotEmpty) Text('Heard: "$heard"', style: style),
          for (final l in lines) Text(l, style: style),
        ],
      ),
    );
  }
}
