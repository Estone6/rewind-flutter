import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewind/features/stage.dart';

import 'flow_test.dart' show go, phone, start;

void main() {
  testWidgets('a playing tape goes silent when the shelf opens', (t) async {
    phone(t);
    final store = await start(t, const Size(402, 874), sample: true);
    final speeds = <double>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('rewind/tape'),
      (c) async {
        if (c.method == 'move') speeds.add((c.arguments as List)[1] as double);
        return null;
      },
    );
    final tape = store.tapes[1];
    t.state<StageState>(find.byType(Stage)).open(tape, play: tape.clips.first);
    await go(t, 1);
    expect(speeds.last, greaterThan(.5));
    await t.tap(find.bySemanticsLabel('All tapes'));
    await go(t, 1);
    expect(speeds.last, 0);
  });
}
