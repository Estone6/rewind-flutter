import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// The cassette, drawn once in centimetres when the app opens. It stands
/// upright with the label on the left. The light comes from the top left.
class Art {
  Art._(this.front, this.pack, this.hub);
  final ui.Image front, pack, hub;

  /// The shell with its coloured sheet. Each colour is drawn once, when needed.
  final _backs = <int, ui.Image>{};
  ui.Image back(int color) => _backs[color] ??= _draw(
    const Size(7, 10.8),
    (c) => _back(c, plastics[color]),
  );

  static const reels = [Offset(-.25, -2.125), Offset(-.25, 2.125)];

  static Art draw() => Art._(
    _draw(const Size(7, 10.8), _front),
    _draw(const Size(5.2, 5.2), _pack),
    _draw(const Size(2.6, 2.6), _hub),
  );

  static ui.Image _draw(Size s, void Function(Canvas) paint) {
    const px = 165.0;
    final r = ui.PictureRecorder();
    paint(
      Canvas(r)
        ..scale(px)
        ..translate(s.width / 2, s.height / 2),
    );
    final p = r.endRecording();
    final i = p.toImageSync((s.width * px).round(), (s.height * px).round());
    p.dispose();
    return i;
  }
}

/// A colour to choose: lit, middle and shaded, and its shadow.
class Plastic {
  const Plastic(this.name, this.lit, this.mid, this.low, this.shadow);
  final String name;
  final Color lit, mid, low, shadow;
}

const plastics = [
  Plastic(
    'Yellow',
    Color(0xFFFFE03A),
    Color(0xFFFFCD12),
    Color(0xFFF6B500),
    Color(0xFF7A4A00),
  ),
  Plastic(
    'Red',
    Color(0xFFFF7F6B),
    Color(0xFFF65A45),
    Color(0xFFE03A28),
    Color(0xFF5E0C00),
  ),
  Plastic(
    'Blue',
    Color(0xFF7DB2FF),
    Color(0xFF4886F8),
    Color(0xFF2A60DC),
    Color(0xFF07235F),
  ),
  Plastic(
    'Green',
    Color(0xFF6FE3B0),
    Color(0xFF2FC78A),
    Color(0xFF12A36A),
    Color(0xFF003D27),
  ),
  Plastic(
    'Lilac',
    Color(0xFFD6C2FF),
    Color(0xFFB59CF6),
    Color(0xFF9674E8),
    Color(0xFF301568),
  ),
  Plastic(
    'Black',
    Color(0xFF555A66),
    Color(0xFF32363F),
    Color(0xFF1D2027),
    Color(0xFF000000),
  ),
];

Paint _blur(Color c, double by) => Paint()
  ..color = c
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, by);

Path _round(double l, double t, double r, double b, double radius) => Path()
  ..addRRect(
    RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(radius)),
  );

Path _circle(Offset o, double r) =>
    Path()..addOval(Rect.fromCircle(center: o, radius: r));

/// Lit on the edges that face the light, dark on the ones that face away.
void bevel(
  Canvas c,
  Path p,
  double w, {
  double light = .9,
  double dark = .35,
  bool sunk = false,
}) {
  c.save();
  c.clipPath(p);
  for (final (sign, color) in [
    (1.0, Colors.white.withValues(alpha: light)),
    (-1.0, Colors.black.withValues(alpha: dark)),
  ]) {
    final d = w * .45 * (sunk ? -sign : sign);
    c.drawPath(
      p.shift(Offset(d, d)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 1.5
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .4),
    );
  }
  c.restore();
}

/// A solid piece standing [height] above what is under it.
void _solid(
  Canvas c,
  Path p,
  List<Color> colors, {
  double height = .1,
  double edge = .05,
  double light = .9,
  double dark = .3,
}) {
  c.drawPath(
    p.shift(Offset(height * .7, height * .9)),
    _blur(const Color(0x73402A00), height * .6),
  );
  c.drawPath(
    p,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(p.getBounds()),
  );
  bevel(c, p, edge, light: light, dark: dark);
}

const _white = [Color(0xFFFFFFFF), Color(0xFFE3E4E8)];
const _steel = [Color(0xFFFAFBFC), Color(0xFF9DA2AB), Color(0xFFDFE2E6)];
final _body = _round(-3.19, -5.02, 3.19, 5.02, .34);

void _back(Canvas c, Plastic color) {
  // The clear shell: almost nothing, with a bright and a dark rim.
  c.drawPath(_body, Paint()..color = const Color(0xCCE9EDF2));
  bevel(c, _body, .09, light: 1, dark: .28);

  final sheet = _round(-2.95, -4.78, 2.95, 4.78, .17);
  c.drawPath(
    sheet,
    Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-.8, -1),
        end: const Alignment(.8, 1),
        colors: [color.lit, color.mid, color.low],
        stops: const [0, .5, 1],
      ).createShader(sheet.getBounds()),
  );
  c.save();
  c.clipPath(sheet);
  // The wall of the shell throws a soft shadow on the sheet.
  c.drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(const Rect.fromLTRB(-4, -6, 4, 6))
      ..addPath(_round(-2.87, -4.69, 3.1, 4.95, .2), Offset.zero),
    _blur(color.shadow.withValues(alpha: .34), .1),
  );
  c.restore();

  for (final y in const [-4.38, 4.38]) {
    final o = Offset(2.42, y);
    _solid(c, _circle(o, .31), _white, height: .22, edge: .06);
    _solid(c, _circle(o, .1), _steel, height: .04, edge: .03);
  }
  for (final y in const [-1.75, 1.75]) {
    final p = _circle(Offset(2.52, y), .2);
    c.drawPath(p, Paint()..color = const Color(0x40FFFFFF));
    bevel(c, p, .05, light: .9, dark: .3);
    bevel(c, _circle(Offset(2.52, y), .12), .04, sunk: true, dark: .3);
  }
  _solid(
    c,
    _round(2.6, -.3, 2.8, .3, .04),
    const [Color(0xFFB98058), Color(0xFF94603C)],
    height: .12,
    light: .3,
  );
  _solid(
    c,
    _round(2.53, -.95, 2.61, .95, .02),
    const [Color(0xFFFFC79B), Color(0xFFC97744)],
    height: .16,
    edge: .02,
  );
}

void _screw(Canvas c, Offset o) {
  _solid(c, _circle(o, .2), _steel, height: .05, edge: .05, dark: .5);
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(.4 + o.dy); // no two are turned the same
  final cross = Path.combine(
    PathOperation.union,
    _round(-.125, -.03, .125, .03, .01),
    _round(-.03, -.125, .03, .125, .01),
  );
  c.drawPath(cross, Paint()..color = const Color(0xFF34373E));
  c.restore();
}

void _front(Canvas c) {
  final holes = Path()
    ..addPath(_circle(Art.reels[0], .6), Offset.zero)
    ..addPath(_circle(Art.reels[1], .6), Offset.zero);
  final cover = Path.combine(PathOperation.difference, _body, holes);

  // A window reflected in the plastic: two slanted bands with sharp edges.
  c.save();
  c.clipPath(cover);
  for (final (y, h, a) in const [(-3.2, 2.5, .17), (-.1, .55, .12)]) {
    c.drawPath(
      Path()..addPolygon([
        Offset(-3.3, y + 3.3),
        Offset(3.3, y - 1.4),
        Offset(3.3, y - 1.4 + h),
        Offset(-3.3, y + 3.3 + h),
      ], true),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white.withValues(alpha: a * 1.6),
            Colors.white.withValues(alpha: a * .25),
          ],
        ).createShader(Rect.fromLTRB(-3.3, y - 1.4, 3.3, y + 3.3 + h)),
    );
  }
  c.restore();
  bevel(c, _body, .07, light: 1, dark: .2);
  bevel(c, _round(-3.08, -4.91, 3.08, 4.91, .26), .03, light: .8, dark: .14);
  for (final o in Art.reels) {
    for (final (r, dark) in const [(.71, .30), (.62, .45)]) {
      c.drawCircle(
        o,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .025
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Colors.black.withValues(alpha: dark),
            ],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }
  }

  // The thicker part over the tape's opening.
  final lip = Path()
    ..moveTo(3.13, -3.2)
    ..quadraticBezierTo(3.13, -3.35, 2.98, -3.31)
    ..lineTo(2.08, -3.05)
    ..quadraticBezierTo(1.95, -3.02, 1.95, -2.88)
    ..lineTo(1.95, 2.88)
    ..quadraticBezierTo(1.95, 3.02, 2.08, 3.05)
    ..lineTo(2.98, 3.31)
    ..quadraticBezierTo(3.13, 3.35, 3.13, 3.2)
    ..close();
  c.save();
  c.clipPath(Path.combine(PathOperation.difference, cover, lip));
  c.drawPath(
    lip.shift(const Offset(.05, .1)),
    _blur(const Color(0x59704600), .08),
  );
  c.restore();
  c.drawPath(lip, Paint()..color = const Color(0x24FFFFFF));
  bevel(c, lip, .07, light: 1, dark: .3);

  final label = _round(-2.98, -4.28, -1.72, 4.28, .12);
  _solid(
    c,
    label,
    const [Color(0xFFFFFFFF), Color(0xFFF1EFE9)],
    height: .05,
    edge: .015,
    dark: .15,
  );
  c.save();
  c.clipPath(label);
  c.drawRect(
    const Rect.fromLTRB(-1.92, -4.3, -1.7, 4.3),
    Paint()..color = const Color(0xFFF0412E),
  );
  c.restore();
  c.drawRect(
    const Rect.fromLTRB(-2.175, -4.02, -2.16, 3.28),
    Paint()..color = const Color(0xFFC3C9D6),
  );
  c.drawPath(
    _round(-2.79, 3.5, -2.17, 4.1, .11),
    Paint()..color = const Color(0xFF16181D),
  );
  _write(c, 'A', const Offset(-2.48, 3.8), .46, 'Bricolage', Colors.white, .5);
  for (final o in const [
    Offset(-2.8, -4.62),
    Offset(2.8, -4.62),
    Offset(-2.8, 4.62),
    Offset(2.8, 4.62),
    Offset(2.24, 0),
  ]) {
    _screw(c, o);
  }
}

/// Reads from the bottom up, like the label of a tape stood on its side.
/// Shrinks to fit [room].
void _write(
  Canvas c,
  String s,
  Offset at,
  double size,
  String font,
  Color color,
  double centre, [
  double room = 99,
]) {
  // Text is laid out large and scaled down: letters are not made for .5 cm.
  final t = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: font,
        fontSize: 100,
        fontWeight: font == 'Bricolage' ? FontWeight.w600 : FontWeight.w700,
        color: color,
      ),
    ),
  )..layout();
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(-pi / 2);
  c.scale(min(size / 100, room / max(1, t.width)));
  t.paint(c, Offset(-t.width * centre, -t.height / 2));
  c.restore();
  t.dispose();
}

/// What you wrote on the label.
void handwriting(Canvas c, String s) => _write(
  c,
  s,
  const Offset(-2.44, 3.2),
  .82,
  'Bradley Hand',
  const Color(0xFF2338B0),
  0,
  7.1,
);

/// A full reel. Tape wound tight shines in two fans, like a record.
void _pack(Canvas c) {
  const full = Rect.fromLTRB(-2.55, -2.55, 2.55, 2.55);
  const dark = Color(0xFF1F130E), mid = Color(0xFF38231A);
  const lit = Color(0xFF8A6654), warm = Color(0xFF55392B);
  c.drawOval(
    full,
    Paint()
      ..shader = const SweepGradient(
        colors: [
          mid, warm, mid, dark, dark, mid, //
          lit, mid, dark, dark, mid,
        ],
        stops: [0, .115, .2, .3, .42, .53, .625, .71, .8, .92, 1],
      ).createShader(full),
  );
  final rnd = Random(5);
  for (var r = 1.05; r < 2.55; r += .012 + rnd.nextDouble() * .03) {
    final up = rnd.nextBool();
    c.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .008 + rnd.nextDouble() * .025
        ..color = (up ? const Color(0xFFD9B49E) : Colors.black).withValues(
          alpha: rnd.nextDouble() * (up ? .10 : .26),
        ),
    );
  }
}

/// The part of the hub that looks the same however far it has turned.
void _hub(Canvas c) {
  _solid(c, _circle(Offset.zero, 1.1), _white, height: .07, edge: .07);
  final step = _circle(Offset.zero, .83);
  c.drawPath(
    step,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFDFE1E6), Color(0xFFFFFFFF)],
      ).createShader(step.getBounds()),
  );
  bevel(c, step, .05, sunk: true, light: .9, dark: .3);
}

/// The hole with six teeth that the player's spindle turns.
final teeth = () {
  final p = <Offset>[];
  for (var i = 0; i < 6; i++) {
    const w = .1, r = .52;
    final a = pi / 3 * i;
    for (var j = 0; j <= 12; j++) {
      p.add(Offset.fromDirection(a + w / r + (pi / 3 - 2 * w / r) * j / 12, r));
    }
    final b = a + pi / 3, along = Offset.fromDirection(b);
    final side = Offset(-along.dy, along.dx);
    p
      ..add(along * .30 - side * w * .75)
      ..add(along * .27 - side * w * .4)
      ..add(along * .27 + side * w * .4)
      ..add(along * .30 + side * w * .75);
  }
  return Path()..addPolygon(p, true);
}();

void turningHub(Canvas c, double angle, Plastic color) {
  final hole = teeth.transform(Matrix4.rotationZ(angle).storage);
  c.drawPath(hole, Paint()..color = Color.lerp(color.low, color.shadow, .12)!);
  c.save();
  c.clipPath(hole);
  c.drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(const Rect.fromLTRB(-1, -1, 1, 1))
      ..addPath(hole, const Offset(.07, .09)),
    _blur(color.shadow.withValues(alpha: .7), .05),
  );
  c.restore();
  c.drawPath(
    hole,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .022
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x66000000), Color(0xFFFFFFFF)],
      ).createShader(const Rect.fromLTRB(-.5, -.5, .5, .5)),
  );
  final mark = _circle(Offset.fromDirection(angle, .965), .07);
  c.drawPath(mark, Paint()..color = const Color(0xFFF0412E));
  bevel(c, mark, .02, light: .5, dark: .25);
}
