import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewind/core/store.dart';
import 'package:rewind/features/scene.dart';
import 'package:rewind/features/stage.dart';
import 'package:rewind/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> go(WidgetTester t, double seconds) async {
  for (var i = 0; i < seconds * 30; i++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

/// Stands in for the phone: hears 4 seconds each time.
List<String> phone(WidgetTester t, {String mic = 'on'}) {
  final calls = <String>[];
  final m = t.binding.defaultBinaryMessenger;
  m.setMockMethodCallHandler(const MethodChannel('rewind/tape'), (c) async {
    if (c.method != 'move' && c.method != 'level') calls.add(c.method);
    return switch (c.method) {
      'record' => mic,
      'stop' => 4.0,
      'level' => -20.0,
      _ => null,
    };
  });
  m.setMockMethodCallHandler(const MethodChannel('rewind/reminders'), (
    c,
  ) async {
    calls.add('remind-${c.method}');
    return c.method == 'ask' ? true : null;
  });
  return calls;
}

Future<Store> start(WidgetTester t, Size size, {bool sample = false}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  final store = Store(await SharedPreferences.getInstance());
  if (sample) store.fillSample();
  await t.pumpWidget(RewindApp(store: store));
  await go(t, 1);
  return store;
}

Scene scene(WidgetTester t) => t.state<StageState>(find.byType(Stage)).s;

void main() {
  for (final (name, size) in const [
    ('small', Size(375, 667)),
    ('large', Size(402, 874)),
  ]) {
    testWidgets('from the first turn to the shelf, $name', (t) async {
      final calls = phone(t);
      final store = await start(t, size);
      final s = scene(t);

      // Turn the big reel round with a finger.
      final o = s.centre + s.reel(1) * s.cm;
      final g = await t.startGesture(o + Offset(1.8 * s.cm, 0));
      for (var i = 1; i <= 40; i++) {
        await g.moveTo(o + Offset.fromDirection(-i * .15, 1.8 * s.cm));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      expect(s.awake, isTrue);
      await go(t, 1);
      await t.tap(find.text('Get started'));
      await go(t, 1.2);
      expect(s.mode, Mode.label);
      expect(s.turn.x, closeTo(1, .01));

      await t.enterText(find.byType(TextField), 'winter days');
      await t.tap(find.bySemanticsLabel('Blue'));
      await go(t, .5);
      expect(s.label, 'winter days');
      await t.tap(find.text('That’s my tape'));
      await go(t, 1);

      await t.tap(find.bySemanticsLabel('Record'));
      await go(t, 2);
      expect(s.recording, isTrue);
      await go(t, 4); // stops by itself after five seconds
      expect(s.recording, isFalse);
      expect(store.tapes.first.clips.single.seconds, 4);
      await t.tap(find.text('Keep going'));
      await go(t, 1);

      await t.drag(
        find.bySemanticsLabel('Reminder time'),
        const Offset(-90, 0),
      );
      await go(t, 1);
      await t.tap(find.text('Remind me'));
      await go(t, 1.2);
      expect(s.mode, Mode.home);
      expect(store.remind, 22 * 60);
      expect(calls, contains('remind-ask'));

      // At home: a second note, renamed, then erased.
      await t.tap(find.bySemanticsLabel('Record'));
      await go(t, 3);
      await t.tap(find.bySemanticsLabel('Stop recording'));
      await go(t, 1);
      expect(store.tapes.first.clips.length, 2);
      expect(s.tape.length, 8);
      await t.tap(find.bySemanticsLabel('Rename'));
      await go(t, .6);
      await t.enterText(find.byType(TextField), 'Tea with Sam');
      await t.tap(find.text('Save'));
      await go(t, .6);
      expect(find.text('Tea with Sam'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Erase'));
      await go(t, .6);
      await t.tap(find.text('Erase'));
      await go(t, .6);
      expect(store.tapes.first.clips.length, 1);
      expect(calls, contains('delete'));
      expect(s.tape.length, 4);

      // Restarting opens straight at home.
      final again = Store(await SharedPreferences.getInstance());
      expect(again.ready, isTrue);
      expect(again.tapes.first.label, 'winter days');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('search and play an old tape, $name', (t) async {
      phone(t);
      final store = await start(t, size, sample: true);
      final s = scene(t);
      expect(store.yearAgo(DateTime.now()), isNotNull);
      await t.tap(find.bySemanticsLabel('All tapes'));
      await go(t, .8);
      expect(find.text('This week'), findsWidgets);
      await t.enterText(find.byType(TextField), 'keys');
      await go(t, .3);
      await t.tap(find.text('Keys!'));
      await go(t, 1.2);
      expect(s.label, 'new flat');
      expect(s.tape.playing, isTrue);
      expect(find.text('Keys!'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Pause'));
      await go(t, .3);
      expect(s.tape.playing, isFalse);
      await t.tap(find.bySemanticsLabel('Back to this week'));
      await go(t, 1);
      expect(s.label, 'our summer');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('without the microphone you can still go on', (t) async {
    phone(t, mic: 'denied');
    await start(t, const Size(402, 874));
    final g = t.state<StageState>(find.byType(Stage))..go(Mode.first);
    await go(t, .6);
    await t.tap(find.bySemanticsLabel('Record'));
    await go(t, .6);
    expect(find.text('Open Settings'), findsOneWidget);
    await t.tap(find.text('Not now').last);
    await go(t, .6);
    expect(g.s.mode, Mode.remind);
    await t.tap(find.text('No reminder'));
    await go(t, .8);
    expect(g.s.mode, Mode.home);
    expect(g.store.remind, isNull);
    await t.pumpWidget(const SizedBox());
  });
}
