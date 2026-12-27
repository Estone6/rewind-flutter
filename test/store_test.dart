import 'package:flutter_test/flutter_test.dart';
import 'package:rewind/core/reminders.dart';
import 'package:rewind/core/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<Store> store() async => Store(await SharedPreferences.getInstance());

  test('one tape a week, kept after a restart', () async {
    final s = await store();
    final t = s.week(DateTime(2026, 12, 27)); // a Sunday
    expect(t.monday, DateTime(2026, 12, 21));
    expect(s.week(DateTime(2026, 12, 21)), same(t));
    expect(s.week(DateTime(2026, 12, 28)), isNot(same(t)));
    t.clips.add(Clip(DateTime(2026, 12, 27, 21), 12.5, 'a.m4a', 'Snow'));
    t.label = 'cold week';
    s.save();
    final again = await store();
    expect(again.tapes.length, 2);
    expect(again.tapes.last.label, 'cold week');
    expect(again.tapes.last.clips.single.seconds, 12.5);
  });

  test('finds the clip under the head, a year ago, and by words', () async {
    final s = await store();
    final a = Clip(DateTime(2025, 12, 27, 9), 10, 'a', 'First snow');
    final b = Clip(DateTime(2025, 12, 28, 9), 5, 'b', 'Soup');
    final t = s.week(a.at)..clips.addAll([a, b]);
    expect(t.start(b), 10);
    expect(t.clipAt(9.9), a);
    expect(t.clipAt(10), b);
    expect(t.clipAt(15), b);
    expect(s.yearAgo(DateTime(2026, 12, 27))?.$2, a);
    expect(s.yearAgo(DateTime(2026, 12, 26)), isNull);
    expect(s.search('SNOW').single.$2, a);
    expect(s.search('sunday').single.$2, b);
    s.remove(t, a);
    expect(t.start(b), 0);
  });

  test('reminds only on days still open', () {
    final now = DateTime(2026, 12, 27, 20);
    expect(reminderDays(now, 21 * 60, false).first, DateTime(2026, 12, 27, 21));
    expect(reminderDays(now, 21 * 60, true).first, DateTime(2026, 12, 28, 21));
    expect(reminderDays(now, 9 * 60, false).first, DateTime(2026, 12, 28, 9));
  });
}
