// Draws the logo. Run tool/icon.sh to put it in every app icon.
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewind/core/art.dart';

void main() {
  testWidgets('icon', (t) async {
    final r = ui.PictureRecorder(), c = Canvas(r);
    const y = plastics;
    c.drawRect(
      const Rect.fromLTWH(0, 0, 1024, 1024),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, const Offset(1024, 1024), [
          y[0].lit,
          y[0].low,
        ]),
    );
    c.translate(512, 512);
    c.scale(172);
    final pack = Rect.fromCircle(center: Offset.zero, radius: 2.4);
    c.drawCircle(
      const Offset(.2, .28),
      2.36,
      Paint()
        ..color = y[0].shadow.withValues(alpha: .5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .25),
    );
    void image(ui.Image i, double size) => c.drawImageRect(
      i,
      Offset.zero & Size(i.width * 1.0, i.height * 1.0),
      Rect.fromCircle(center: Offset.zero, radius: size / 2),
      Paint()..filterQuality = FilterQuality.high,
    );
    final art = Art.draw();
    c.save();
    c.clipPath(Path()..addOval(pack));
    image(art.pack, 5.2);
    c.restore();
    c.scale(1.25);
    image(art.hub, 2.6);
    turningHub(c, -pi / 4, y[0]);
    final p = r.endRecording();
    await t.runAsync(() async {
      final img = await p.toImage(1024, 1024);
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        Platform.environment['OUT']!,
      ).writeAsBytesSync(d!.buffer.asUint8List());
    });
  });
}
