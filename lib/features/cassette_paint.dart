import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/art.dart';
import 'scene.dart';
import 'tape.dart';

/// Stacks the drawn layers at their real heights, so the inside shifts
/// behind the clear cover when the cassette leans.
class CassettePaint extends CustomPainter {
  CassettePaint(this.s) : super(repaint: s);
  final Scene s;

  static final _good = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  void _image(Canvas c, ui.Image i, Offset at, double w, double h) =>
      c.drawImageRect(
        i,
        Offset.zero & Size(i.width.toDouble(), i.height.toDouble()),
        Rect.fromCenter(center: at, width: w, height: h),
        _good,
      );

  void _at(Canvas c, double height, VoidCallback draw) {
    // The camera is 38 cm away; the cassette turns around its middle.
    final m = Matrix4.identity()
      ..setEntry(3, 2, -1 / 38)
      ..rotateX(s.leanX.x)
      ..rotateY(s.leanY.x)
      ..rotateZ(s.turn.x * pi / 2)
      ..translateByDouble(0, 0, height - .6, 1);
    c.save();
    c.transform(m.storage);
    draw();
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = s.tape, color = plastics[s.color];
    final c = canvas;
    c.save();
    c.translate(s.centre.dx, s.centre.dy + s.rise.x * size.height * .75);
    c.scale(s.cm);

    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 6.3, height: 9.95),
      const Radius.circular(.34),
    );
    _at(c, -.1, () {
      for (final (dy, blur, a) in const [(.5, .55, .20), (.12, .12, .16)]) {
        c.drawRRect(
          body.shift(
            // Falls down the screen however the cassette is turned.
            Offset.fromDirection(
              Offset(dy * .5, dy).direction - s.turn.x * pi / 2,
              dy,
            ),
          ),
          Paint()
            ..color = const Color(0xFF3A3420).withValues(alpha: a)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
        );
      }
    });
    _at(c, .2, () {
      _image(c, s.art.back(s.color), Offset.zero, 7, 10.8);
      c.save();
      c.clipRRect(body.deflate(.2));
      for (var i = 0; i < 2; i++) {
        c.drawCircle(
          s.reel(i) + const Offset(.26, .24),
          t.radius(i),
          Paint()
            ..color = color.shadow.withValues(alpha: .5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .2),
        );
      }
      c.restore();
    });
    _at(c, .55, () => _ribbon(c));
    for (var i = 0; i < 2; i++) {
      final o = s.reel(i), r = t.radius(i);
      _at(c, .8, () {
        c.save();
        c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
        _image(c, s.art.pack, o, 5.2, 5.2);
        c.restore();
        c.drawCircle(
          o,
          r - .02,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .04
            ..color = const Color(0xFF120B08),
        );
        c.drawCircle(
          o + const Offset(.07, .07),
          Tape.hub,
          Paint()
            ..color = const Color(0x99000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .08),
        );
      });
      _at(c, .9, () {
        // Only the teeth and the mark turn. The light on the hub stays put.
        final a = t.turned[i] + s.tug * t.radius(1) / t.radius(i);
        _image(c, s.art.hub, o, 2.6, 2.6);
        c.save();
        c.translate(o.dx, o.dy);
        turningHub(c, a, color);
        c.restore();
      });
    }
    if (s.hint > .01) _at(c, .95, () => _arrow(c));
    _at(c, 1.2, () {
      _image(c, s.art.front, Offset.zero, 7, 10.8);
      handwriting(c, s.label);
      if (s.shine >= 0) _shine(c, body);
    });
    c.restore();
  }

  /// The strip of tape from one reel, around the rollers, to the other.
  void _ribbon(Canvas c) {
    final path = Path();
    const roller = Offset(4.38, -2.42), rr = .31;
    for (final (i, side) in const [(0, 1.0), (1, -1.0)]) {
      // Lying down, as the cassette was modelled; y points up.
      const o = Offset(2.125, .25);
      final r = s.tape.radius(i), d = roller - o;
      final n = d.direction + acos((r - rr) / d.distance);
      final pts = [
        o + Offset.fromDirection(n, r),
        for (var k = 0; k <= 10; k++)
          roller + Offset.fromDirection(n + (-pi / 2 - n) * k / 10, rr),
        const Offset(0, -2.73),
      ];
      path.addPolygon([
        for (final p in pts) Offset(-p.dy, -p.dx * side),
      ], false);
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .06
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF3A2117),
    );
  }

  /// Shows which way to turn.
  void _arrow(Canvas c) {
    final o = s.reel(1);
    const r = 1.78;
    final t = s.still ? .8 : (s.time % 2.4) / 1.3;
    final go = Curves.easeInOutCubic.transform(t.clamp(0, 1).toDouble());
    final fade = s.still ? 1.0 : (1 - ((t - 1.35) / .4).clamp(0.0, 1.0));
    final p = Paint()
      ..color = Colors.white.withValues(alpha: s.hint * fade)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = .13;
    const from = 1.15;
    final sweep = -.1 - 1.75 * go, end = from + sweep;
    c.drawArc(Rect.fromCircle(center: o, radius: r), from, sweep, false, p);
    final tip = o + Offset.fromDirection(end, r);
    final ahead = end - pi / 2 + .12;
    c.drawPath(
      Path()..addPolygon([
        tip - Offset.fromDirection(ahead - .7, .34),
        tip,
        tip - Offset.fromDirection(ahead + .7, .34),
      ], false),
      p,
    );
  }

  void _shine(Canvas c, RRect body) {
    final x = -9 + 18 * Curves.easeInOut.transform(s.shine.clamp(0, 1));
    c.save();
    c.clipRRect(body);
    c.rotate(.5);
    final band = Rect.fromCenter(center: Offset(x, 0), width: 3, height: 20);
    c.drawRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x73FFFFFF), Color(0x00FFFFFF)],
        ).createShader(band),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(CassettePaint old) => old.s != s;
}

/// A tape lying on the shelf: flat, still, and wound as full as it is.
class SmallCassette extends StatelessWidget {
  const SmallCassette(
    this.art, {
    super.key,
    required this.color,
    required this.label,
    required this.share,
    required this.width,
  });
  final Art art;
  final int color;
  final String label;
  final double share, width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 6.38 / 10.04),
    painter: _Small(art, color, label, share),
  );
}

class _Small extends CustomPainter {
  _Small(this.art, this.color, this.label, this.share);
  final Art art;
  final int color;
  final String label;
  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    final c = canvas;
    void image(ui.Image i, Offset at, double w, double h) => c.drawImageRect(
      i,
      Offset.zero & Size(i.width.toDouble(), i.height.toDouble()),
      Rect.fromCenter(center: at, width: w, height: h),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final t = Tape()
      ..capacity = 1
      ..at = share.clamp(0, 1);
    c.translate(size.width / 2, size.height / 2);
    c.scale(size.width / 10.04);
    c.rotate(pi / 2);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(.3, 0), width: 6.2, height: 9.8),
        const Radius.circular(.34),
      ),
      Paint()
        ..color = const Color(0x40303A55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .3),
    );
    image(art.back(color), Offset.zero, 7, 10.8);
    for (var i = 0; i < 2; i++) {
      final o = Art.reels[i];
      c.save();
      c.clipPath(
        Path()..addOval(Rect.fromCircle(center: o, radius: t.radius(i))),
      );
      image(art.pack, o, 5.2, 5.2);
      c.restore();
      image(art.hub, o, 2.6, 2.6);
      c.save();
      c.translate(o.dx, o.dy);
      turningHub(c, .4 + i, plastics[color]);
      c.restore();
    }
    image(art.front, Offset.zero, 7, 10.8);
    handwriting(c, label);
  }

  @override
  bool shouldRepaint(_Small old) =>
      old.color != color || old.label != label || old.share != share;
}
