import 'dart:math';

import 'package:flutter/material.dart';

import '../core/art.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'scene.dart';

/// The red button. While recording it turns square, and the ring runs out.
class RecordButton extends StatelessWidget {
  const RecordButton(this.s, {super.key, required this.seconds, this.onTap});
  final VoidCallback? onTap;
  final Scene s;
  final double seconds;

  @override
  Widget build(BuildContext context) => Press(
    label: s.recording ? 'Stop recording' : 'Record',
    onTap: onTap ?? () => s.recording ? s.stop() : s.record(seconds),
    child: SizedBox.square(
      dimension: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: const Size.square(84), painter: _Ring(s)),
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: s.recording ? 30 : 64,
            height: s.recording ? 30 : 64,
            decoration: BoxDecoration(
              color: C.red,
              borderRadius: BorderRadius.circular(s.recording ? 9 : 32),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Ring extends CustomPainter {
  _Ring(this.s) : super(repaint: s);
  final Scene s;
  @override
  void paint(Canvas c, Size size) {
    final r = Offset.zero & size;
    c.drawOval(r, Paint()..color = Colors.white);
    if (!s.recording) return;
    c.drawArc(
      r.deflate(3),
      -pi / 2,
      2 * pi * (1 - s.said / s.most),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4
        ..color = C.red,
    );
  }

  @override
  bool shouldRepaint(_Ring old) => false;
}

/// Your voice as it goes onto the tape.
class Levels extends StatelessWidget {
  const Levels(this.s, {super.key, this.height = 44});
  final Scene s;
  final double height;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: _Bars(s),
      ),
    ),
  );
}

class _Bars extends CustomPainter {
  _Bars(this.s) : super(repaint: s);
  final Scene s;
  @override
  void paint(Canvas c, Size size) {
    final n = s.levels.length, w = size.width / n;
    for (var i = 0; i < n; i++) {
      final h = max(4.0, s.levels[i] * size.height);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset((i + .5) * w, size.height / 2),
            width: min(5, w * .55),
            height: h,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = C.red.withValues(alpha: .25 + .75 * (i + 1) / n),
      );
    }
  }

  @override
  bool shouldRepaint(_Bars old) => false;
}

class Swatches extends StatelessWidget {
  const Swatches({super.key, required this.color, required this.onPick});
  final int color;
  final ValueChanged<int> onPick;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final (i, p) in plastics.indexed)
        Semantics(
          selected: i == color,
          child: Press(
            label: p.name,
            onTap: () => onPick(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              width: 48,
              height: 48,
              padding: EdgeInsets.all(i == color ? 5 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: i == color ? C.ink : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [p.lit, p.low],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// The white field you write the label or a title in.
class PaperField extends StatelessWidget {
  const PaperField(
    this.text, {
    super.key,
    required this.hint,
    this.focus,
    this.onDone,
    this.auto = false,
    this.icon,
    this.most = 24,
  });
  final TextEditingController text;
  final String hint;
  final FocusNode? focus;
  final VoidCallback? onDone;
  final bool auto;
  final IconData? icon;
  final int most;
  @override
  Widget build(BuildContext context) => TextField(
    controller: text,
    focusNode: focus,
    autofocus: auto,
    maxLength: most,
    textCapitalization: icon == null
        ? TextCapitalization.sentences
        : TextCapitalization.none,
    textInputAction: icon == null
        ? TextInputAction.done
        : TextInputAction.search,
    onSubmitted: (_) => onDone?.call(),
    cursorColor: C.red,
    style: T.strong,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: T.body,
      counterText: '',
      filled: true,
      fillColor: Colors.white,
      prefixIcon: icon == null ? null : Icon(icon, color: C.soft, size: 22),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

/// A sheet that rises over the page.
Future<X?> showSheet<X>(BuildContext context, Widget child) =>
    showModalBottomSheet<X>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          28,
          24,
          max(
                MediaQuery.viewInsetsOf(c).bottom,
                MediaQuery.paddingOf(c).bottom,
              ) +
              16,
        ),
        child: SingleChildScrollView(child: child),
      ),
    );
