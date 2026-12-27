// Draws the screens to pictures: SHOTS=folder flutter test test/shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewind/features/scene.dart';
import 'package:rewind/features/stage.dart';

import 'flow_test.dart' show go, phone, start;

final out = Platform.environment['SHOTS'];

Future<void> fonts() async {
  for (final (family, files) in [
    ('Bricolage', ['fonts/BricolageGrotesque_600SemiBold.ttf']),
    (
      'Host',
      ['fonts/HostGrotesk_400Regular.ttf', 'fonts/HostGrotesk_600SemiBold.ttf'],
    ),
    (
      'Bradley Hand',
      ['/System/Library/Fonts/Supplemental/Bradley Hand Bold.ttf'],
    ),
    (
      'MaterialIcons',
      [
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ],
    ),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(File(f).readAsBytes().then(ByteData.sublistView));
    }
    await l.load();
  }
}

Future<void> shot(WidgetTester t, String name) async {
  final r = t.binding.renderViews.first;
  await t.runAsync(() async {
    final layer = r.debugLayer! as OffsetLayer;
    final i = await layer.toImage(Offset.zero & r.size * 2);
    final d = await i.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
  });
}

void main() {
  for (final (n, size) in const [
    ('l', Size(402, 874)),
    ('s', Size(375, 667)),
  ]) {
    testWidgets('pictures $n', skip: out == null, (t) async {
      await t.runAsync(fonts);
      phone(t);
      t.view.padding = FakeViewPadding(
        top: n == 'l' ? 124 : 40,
        bottom: n == 'l' ? 68 : 0,
      );
      await start(t, size);
      final g = t.state<StageState>(find.byType(Stage));
      g.go(Mode.label);
      await go(t, 1);
      t.view.viewInsets = const FakeViewPadding(bottom: 600);
      await go(t, 1);
      await shot(t, '$n-1keys');
      t.view.viewInsets = FakeViewPadding.zero;
      g.paint(2);
      g.go(Mode.first);
      await go(t, 1);
      await shot(t, '$n-2first');
      await t.tap(find.bySemanticsLabel('Record'));
      await go(t, 3);
      await shot(t, '$n-3talk');
      await go(t, 5);
      await shot(t, '$n-4said');
      g.go(Mode.remind);
      await go(t, 1);
      await shot(t, '$n-5remind');
      await t.pumpWidget(const SizedBox());
      await start(t, size, sample: true);
      final h = t.state<StageState>(find.byType(Stage));
      h.s.playFrom(30);
      await go(t, 3);
      await shot(t, '$n-6home');
      await t.tap(find.bySemanticsLabel('Record'));
      await go(t, 3);
      await shot(t, '$n-7rec');
      await t.tap(find.bySemanticsLabel('Stop recording'));
      await go(t, 1);
      h.editTape();
      await go(t, 1);
      await shot(t, '$n-8edit');
      await t.tap(find.text('Done'));
      await go(t, 1);
      await t.tap(find.bySemanticsLabel('All tapes'));
      await go(t, 1);
      await shot(t, '$n-9shelf');
      await t.pumpWidget(const SizedBox());
      t.view.reset();
    });
  }
}
