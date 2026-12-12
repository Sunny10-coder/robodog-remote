import 'package:material_ui/material_ui.dart';

/// A thumb joystick. Reports a position from -1 to 1 on each axis while
/// dragged, and (0, 0) when released.
class Joystick extends StatefulWidget {
  const Joystick({super.key, required this.onChanged, this.size = 200});

  final void Function(double dx, double dy) onChanged;
  final double size;

  @override
  State<Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<Joystick> {
  Offset _knob = Offset.zero;

  void _update(Offset local) {
    final radius = widget.size / 2;
    var v = local - Offset(radius, radius);
    if (v.distance > radius) v = v / v.distance * radius;
    setState(() => _knob = v);
    widget.onChanged(v.dx / radius, v.dy / radius);
  }

  void _release() {
    setState(() => _knob = Offset.zero);
    widget.onChanged(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final knobSize = widget.size * 0.38;
    return Semantics(
      label: 'Movement joystick',
      child: GestureDetector(
        onPanStart: (d) => _update(d.localPosition),
        onPanUpdate: (d) => _update(d.localPosition),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surfaceContainerHighest,
            border: Border.all(color: scheme.outline, width: 2),
          ),
          child: Center(
            child: Transform.translate(
              offset: _knob,
              child: Container(
                width: knobSize,
                height: knobSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
