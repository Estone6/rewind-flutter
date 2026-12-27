import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rewind/features/tape.dart';

Tape full() => Tape()
  ..length = 128 / 3
  ..capacity = 128 / 3
  ..at = 3;

void main() {
  test('no tape is lost between the reels', () {
    final t = full();
    double area() => pow(t.radius(0), 2) + pow(t.radius(1), 2) + 0.0;
    final a = area();
    t.turn(1, -9);
    expect(area(), closeTo(a, 1e-9));
    expect(t.radius(1), lessThan(Tape.full));
  });
  test('turning anticlockwise plays forward, and back undoes it', () {
    final t = full(), at = t.at;
    t.turn(1, -.01);
    expect(t.at, greaterThan(at));
    t.turn(1, .01);
    expect(t.at, closeTo(at, 1e-4));
  });
  test('stops at the ends', () {
    final t = full();
    expect(t.turn(1, 1000), isFalse);
    expect(t.at, 0);
    expect(t.radius(0), Tape.hub);
  });
  test('plays at normal speed, and goes back when it runs out', () {
    final t = full()
      ..playing = true
      ..loops = true;
    for (var i = 0; i < 180; i++) {
      t.run(1 / 60);
    }
    expect(t.rate, closeTo(1, .01));
    t.move(t.length);
    for (var i = 0; i < 30; i++) {
      t.run(1 / 60);
    }
    expect(t.rate, lessThan(-5));
    for (var i = 0; i < 600; i++) {
      t.run(1 / 60);
    }
    expect(t.rate, closeTo(1, .05));
  });

  test('winds to a spot and stays there', () {
    for (final g in [0.0, 1.2, 20.0, 128 / 3]) {
      final t = full()..goal = g;
      for (var i = 0; i < 240; i++) {
        t.run(1 / 60);
      }
      expect(t.goal, isNull);
      expect(t.at, closeTo(g, .001));
    }
  });
}
