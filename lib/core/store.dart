import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sound.dart';

const _months = 'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec';
String dayMonth(DateTime d) => '${d.day} ${_months.split(' ')[d.month - 1]}';
const weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', //
  'Friday', 'Saturday', 'Sunday',
];
String clock(double seconds) {
  final s = seconds.round();
  return '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
}

/// What the time is. Tests and films set their own.
DateTime Function() timeNow = DateTime.now;

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime mondayOf(DateTime d) =>
    DateTime(d.year, d.month, d.day - d.weekday + 1);

/// One recording.
class Clip {
  Clip(this.at, this.seconds, this.file, this.title);
  final DateTime at;
  final double seconds;
  final String file;
  String title;

  Map<String, Object> toJson() => {
    'at': at.toIso8601String(),
    'seconds': seconds,
    'file': file,
    'title': title,
  };
  Clip.fromJson(Map<String, dynamic> j)
    : at = DateTime.parse(j['at'] as String),
      seconds = (j['seconds'] as num).toDouble(),
      file = j['file'] as String,
      title = j['title'] as String;
}

/// One week.
class Cassette {
  Cassette(this.monday, this.color, this.label, [List<Clip>? clips])
    : clips = clips ?? [];
  final DateTime monday;
  int color;
  String label;
  final List<Clip> clips;

  double get seconds => clips.fold(0, (a, c) => a + c.seconds);
  String get dates =>
      '${dayMonth(monday)} – '
      '${dayMonth(DateTime(monday.year, monday.month, monday.day + 6))}';

  /// Where a clip starts on the tape.
  double start(Clip c) =>
      clips.takeWhile((x) => x != c).fold(0, (a, c) => a + c.seconds);

  /// The clip under the tape head.
  Clip? clipAt(double t) {
    for (final c in clips) {
      if (t < c.seconds - .02) return c;
      t -= c.seconds;
    }
    return clips.lastOrNull;
  }

  Map<String, Object> toJson() => {
    'monday': monday.toIso8601String(),
    'color': color,
    'label': label,
    'clips': [for (final c in clips) c.toJson()],
  };
  Cassette.fromJson(Map<String, dynamic> j)
    : monday = DateTime.parse(j['monday'] as String),
      color = j['color'] as int,
      label = j['label'] as String,
      clips = [
        for (final c in j['clips'] as List)
          Clip.fromJson(c as Map<String, dynamic>),
      ];
}

String titleFor(DateTime d) => switch (d.hour) {
  < 5 => 'Late night',
  < 12 => 'Morning note',
  < 17 => 'Afternoon note',
  < 21 => 'Evening note',
  _ => 'Before bed',
};

/// Every tape, kept on this phone.
class Store extends ChangeNotifier {
  Store(this._prefs) {
    if (_prefs.getString('rewind') case final s?) {
      final j = jsonDecode(s) as Map<String, dynamic>;
      ready = j['ready'] as bool;
      remind = j['remind'] as int?;
      tapes = [
        for (final t in j['tapes'] as List)
          Cassette.fromJson(t as Map<String, dynamic>),
      ];
    }
  }
  final SharedPreferences _prefs;
  bool _sample = false;

  bool ready = false;

  /// Minutes after midnight.
  int? remind;

  /// Newest first.
  List<Cassette> tapes = [];

  void save() {
    if (!_sample) {
      _prefs.setString(
        'rewind',
        jsonEncode({
          'ready': ready,
          'remind': remind,
          'tapes': [for (final t in tapes) t.toJson()],
        }),
      );
    }
    notifyListeners();
  }

  /// The tape of the week [now] is in. A new week gets a new one.
  Cassette week(DateTime now) {
    final m = mondayOf(now);
    for (final t in tapes) {
      if (t.monday == m) return t;
    }
    final t = Cassette(
      m,
      tapes.isEmpty ? 0 : (tapes.first.color + 1) % 6,
      dayMonth(m),
    );
    tapes
      ..add(t)
      ..sort((a, b) => b.monday.compareTo(a.monday));
    return t;
  }

  List<Clip> on(DateTime day) => [
    for (final t in tapes)
      for (final c in t.clips)
        if (dayOf(c.at) == dayOf(day)) c,
  ];

  /// What you said on this day a year ago.
  (Cassette, Clip)? yearAgo(DateTime now) {
    final day = DateTime(now.year - 1, now.month, now.day);
    if (day.month != now.month) return null; // 29 February
    for (final t in tapes) {
      for (final c in t.clips) {
        if (dayOf(c.at) == day) return (t, c);
      }
    }
    return null;
  }

  Iterable<(Cassette, Clip)> search(String words) sync* {
    final w = words.trim().toLowerCase();
    for (final t in tapes) {
      for (final c in t.clips.reversed) {
        final text =
            '${c.title} ${t.label} ${weekdays[c.at.weekday - 1]} '
            '${dayMonth(c.at)}';
        if (text.toLowerCase().contains(w)) yield (t, c);
      }
    }
  }

  void remove(Cassette t, Clip c) {
    t.clips.remove(c);
    if (!_sample) deleteFiles([c.file]);
    save();
  }

  /// Made-up tapes for demos and filming. Never saved.
  void fillSample() {
    _sample = ready = true;
    remind = 21 * 60;
    final now = timeNow(), today = dayOf(now);
    const weeks = [
      (
        'our summer',
        [
          'Rain on the roof',
          'Mum called',
          'The long way home',
          'Pancakes, badly',
          'First swim',
          'Nothing much, good',
          'Everyone at dinner',
        ],
      ),
      (
        'new flat',
        [
          'Keys!',
          'No curtains yet',
          'Met the neighbours',
          'Paint in my hair',
          'It feels like ours',
        ],
      ),
      (
        'road trip',
        [
          'Wrong turn',
          'Best tea so far',
          'Mountains at last',
          'Singing in the car',
        ],
      ),
      ('exam week', ['Two down', 'Library again', 'Done!']),
    ];
    tapes = [];
    var n = 0;
    Clip clip(DateTime d, String title) => Clip(
      DateTime(d.year, d.month, d.day, 21, 4),
      8.0 + (n * 7) % 13,
      'tune#${n++}',
      title,
    );
    for (final (i, (label, titles)) in weeks.indexed) {
      final m = mondayOf(DateTime(today.year, today.month, today.day - 7 * i));
      final t = Cassette(m, i, label);
      for (final (d, title) in titles.indexed) {
        final day = DateTime(m.year, m.month, m.day + d);
        if (day.isBefore(today)) t.clips.add(clip(day, title));
      }
      tapes.add(t);
    }
    final old = DateTime(now.year - 1, now.month, now.day);
    tapes.add(
      Cassette(mondayOf(old), 4, 'last winter', [clip(old, 'Snow, finally')]),
    );
  }
}
