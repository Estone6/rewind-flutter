import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

String timeText(BuildContext c, int minutes) =>
    MaterialLocalizations.of(c).formatTimeOfDay(
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(c),
    );

/// Picks a time like a station on an old radio.
class Tuner extends StatefulWidget {
  const Tuner({super.key, required this.minutes, required this.onChanged});
  final int minutes;
  final ValueChanged<int> onChanged;
  @override
  State<Tuner> createState() => _TunerState();
}

class _TunerState extends State<Tuner> with SingleTickerProviderStateMixin {
  static const _px = 1.5; // points to a minute
  late final _at = AnimationController.unbounded(
    vsync: this,
    value: widget.minutes.toDouble(),
  )..addListener(_moved);
  late int _last = widget.minutes;

  void _moved() {
    final m = (_at.value / 15).round() * 15 % 1440;
    if (m == _last) return;
    _last = m;
    HapticFeedback.selectionClick();
    widget.onChanged(m);
  }

  void _settle(double velocity) {
    final far = _at.value + velocity * .16;
    _at.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 120, damping: 20),
        _at.value,
        (far / 15).round() * 15,
        velocity,
        tolerance: const Tolerance(distance: .05, velocity: .5),
      ),
    );
  }

  void _step(int by) {
    _at.value = (_last + by).toDouble();
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    slider: true,
    label: 'Reminder time',
    value: timeText(context, _last),
    increasedValue: timeText(context, (_last + 15) % 1440),
    decreasedValue: timeText(context, (_last - 15) % 1440),
    onIncrease: () => _step(15),
    onDecrease: () => _step(-15),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragDown: (_) => _at.stop(),
      onHorizontalDragUpdate: (d) => _at.value -= d.delta.dx / _px,
      onHorizontalDragEnd: (d) => _settle(-(d.primaryVelocity ?? 0) / _px),
      onHorizontalDragCancel: () => _settle(0),
      child: Container(
        height: 104,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: CustomPaint(
          painter: _Scale(
            _at,
            (h) => MediaQuery.alwaysUse24HourFormatOf(context)
                ? '$h:00'
                : '${(h + 11) % 12 + 1} ${h < 12 ? 'AM' : 'PM'}',
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _Scale extends CustomPainter {
  _Scale(this.at, this.name) : super(repaint: at);
  final Animation<double> at;
  final String Function(int hour) name;

  @override
  void paint(Canvas c, Size s) {
    const px = _TunerState._px;
    final mid = s.width / 2;
    final from = ((at.value - mid / px) / 15).floor() - 3;
    final to = ((at.value + mid / px) / 15).ceil() + 3;
    for (var i = from; i <= to; i++) {
      final x = mid + (i * 15 - at.value) * px;
      final fade = (1 - pow((x - mid).abs() / mid, 3)).clamp(0.0, 1.0);
      final hour = i % 4 == 0;
      c.drawLine(
        Offset(x, 26),
        Offset(x, hour ? 54 : (i.isEven ? 44 : 38)),
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = (hour ? C.ink : const Color(0xFFB9BEC8)).withValues(
            alpha: fade.toDouble(),
          ),
      );
      if (!hour) continue;
      final t = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: name(i ~/ 4 % 24),
          style: T.body.copyWith(
            fontSize: 14,
            color: C.soft.withValues(alpha: fade.toDouble()),
          ),
        ),
      )..layout();
      t.paint(c, Offset(x - t.width / 2, 66));
      t.dispose();
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(mid - 2, 12, 4, 50),
        const Radius.circular(2),
      ),
      Paint()..color = C.red,
    );
  }

  @override
  bool shouldRepaint(_Scale old) => false;
}
