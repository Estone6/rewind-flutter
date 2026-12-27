import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/art.dart';
import '../core/sound.dart';
import '../core/spring.dart';
import 'tape.dart';

enum Mode { wake, label, first, remind, home }

/// The one cassette on screen, in every step and at home.
class Scene extends ChangeNotifier {
  Scene(this.art);
  final Art art;
  final tape = Tape();

  /// Changes when the words or buttons should, not on every frame.
  final ui = ValueNotifier(0);
  void refresh() => ui.value++;

  Mode mode = Mode.wake;
  bool awake = false, still = false;

  /// The reels swell or shrink gently when a tape holds more or less.
  double room = 60;
  int color = 0;
  String label = 'our summer';

  double time = 0, idle = 0, shine = -1, hint = 0;
  final rise = Spring(1, k: 70, c: 13)..goal = 0;
  final leanX = Spring(-.5, k: 70, c: 10)..goal = 0;
  final leanY = Spring(.35, k: 70, c: 10)..goal = 0;

  // Where the cassette is, how big, and how far it has turned on its side.
  final _x = Spring(0, k: 60, c: 14), _y = Spring(0, k: 60, c: 14);
  final _cm = Spring(0, k: 60, c: 14), turn = Spring(0, k: 60, c: 13);
  late final _all = [rise, leanX, leanY, _x, _y, _cm, turn];
  Offset get centre => Offset(_x.x, _y.x);
  double get cm => _cm.x;
  double get cmGoal => _cm.goal;

  void pose(Offset centre, double cm, {required bool side}) {
    _x.goal = centre.dx;
    _y.goal = centre.dy;
    turn.goal = side ? 1 : 0;
    final first = _cm.x == 0;
    _cm.goal = cm;
    if (first) {
      for (final s in [_x, _y, _cm, turn]) {
        s.jump(s.goal);
      }
    }
  }

  /// Slides in from below, as if just put in the player.
  void insert() {
    if (still) return;
    rise.jump(1);
    rise.goal = 0;
    leanX.x = -.4;
    HapticFeedback.mediumImpact();
  }

  Offset reel(int i) => Art.reels[i];

  // ---- the hand ----
  int? held;
  double _angle = 0, _moved = 0, _wound = 0, _tooth = 0;
  bool _atEnd = false;
  Offset? _tilt;

  Offset _local(Offset p) {
    final v = (p - centre) / cm;
    return Offset.fromDirection(v.direction - turn.x * pi / 2, v.distance);
  }

  void down(Offset p) {
    final q = _local(p);
    idle = 0;
    if (recording) return;
    for (var i = 0; i < 2; i++) {
      final d = q - reel(i);
      if (d.distance < max(tape.radius(i), 1.5) + .1) {
        held = i;
        _angle = d.direction;
        _moved = 0;
        tape.grab();
        HapticFeedback.lightImpact();
        return;
      }
    }
    if (q.dx.abs() < 3.3 && q.dy.abs() < 5.1) _tilt = p;
  }

  /// True when [p] is on the paper label.
  bool onLabel(Offset p) {
    final q = _local(p);
    return q.dx > -3.1 && q.dx < -1.6 && q.dy.abs() < 4.4;
  }

  void drag(Offset p) {
    idle = 0;
    if (held case final i?) {
      final d = _local(p) - reel(i);
      if (d.distance < .25) return; // too close to the middle to tell a turn
      var a = d.direction - _angle;
      if (a > pi) a -= 2 * pi;
      if (a < -pi) a += 2 * pi;
      _angle = d.direction;
      _turn(i, a);
    } else if (_tilt case final from? when !still) {
      leanY.goal = ((p.dx - from.dx) / 300).clamp(-.5, .5);
      leanX.goal = (-(p.dy - from.dy) / 300).clamp(-.45, .45);
    }
  }

  void _turn(int i, double a) {
    final before = tape.at;
    final free = tape.turn(i, a);
    _moved += tape.at - before;
    if (!free && !_atEnd) HapticFeedback.heavyImpact();
    _atEnd = !free;
    if (!free) return;
    _wound += a.abs();
    _tooth += a.abs();
    if (_tooth > pi / 6) {
      _tooth %= pi / 6;
      HapticFeedback.selectionClick();
    }
    if (_wound > 5 && mode == Mode.wake && !awake) wake();
  }

  void wake() {
    awake = tape.playing = true;
    shine = 0;
    HapticFeedback.mediumImpact();
    refresh();
  }

  void up() {
    held = null;
    _tilt = null;
    leanX.goal = leanY.goal = 0;
  }

  /// For people who can't turn the reel.
  void wind(double seconds) {
    if (recording) return;
    tape.goal = (tape.at + seconds).clamp(0, tape.length);
    if (mode == Mode.wake && !awake) wake();
  }

  void hush() => head(tape.at, 0);

  void toggle() {
    if (recording || tape.length == 0) return;
    if (!tape.playing && tape.length - tape.at < .1) tape.goal = 0;
    tape.playing = !tape.playing;
    HapticFeedback.lightImpact();
    refresh();
  }

  void playFrom(double at) {
    if (recording) return;
    tape
      ..goal = at
      ..playing = true;
    HapticFeedback.lightImpact();
    refresh();
  }

  // ---- recording ----
  bool recording = false, _busy = false, denied = false;
  double said = 0, most = 60, _base = 0, _poll = 0;
  String _file = '';

  /// How loud the last moments were, newest last.
  final levels = List.filled(36, 0.0);

  /// Called with the file and its length when a recording is good to keep.
  Future<void> Function(String file, double seconds)? onRecorded;

  Future<void> record(double limit) async {
    if (recording || _busy) return;
    _busy = true;
    tape
      ..playing = false
      ..goal = null
      ..rate = 0;
    held = null;
    hush();
    _file = '${DateTime.now().millisecondsSinceEpoch}.m4a';
    final mic = await startRecording(_file);
    _busy = false;
    denied = mic != Mic.on;
    if (!denied) {
      HapticFeedback.heavyImpact();
      recording = true;
      said = 0;
      most = limit;
      _base = tape.length;
      levels.fillRange(0, levels.length, 0);
    }
    refresh();
  }

  Future<void> stop() async {
    if (!recording || _busy) return;
    _busy = true;
    recording = false;
    HapticFeedback.mediumImpact();
    refresh();
    final seconds = min(await stopRecording(), most);
    if (seconds < .6) {
      // A slip of the finger, not a note.
      tape.length = _base;
      tape.at = min(tape.at, _base);
      await deleteFiles([_file]);
    } else {
      tape.length = _base + seconds;
      tape.at = min(tape.at, tape.length);
      await onRecorded?.call(_file, seconds);
    }
    _busy = false;
    refresh();
  }

  void _listen(double dt) {
    said = min(most, said + dt);
    tape.length = _base + said;
    // Runs to the end of what is recorded, then along with you.
    tape.move((tape.length - tape.at) * (1 - exp(-dt / .12)));
    if ((_poll += dt) > .05) {
      _poll = 0;
      loudness().then((l) {
        for (var i = 1; i < levels.length; i++) {
          levels[i - 1] = levels[i];
        }
        levels.last = l;
      });
    }
    if (said >= most) stop();
  }

  // ---- every frame ----
  Object? _seen;

  /// Anything else the buttons depend on, such as the clip being played.
  Object? Function()? watch;

  void tick(double real) {
    final dt = min(real, 1 / 30);
    if (dt <= 0) return;
    time += dt;
    tape.capacity += (room - tape.capacity) * (1 - exp(-dt / .25));
    idle += dt;
    if (recording) {
      _listen(min(real, .25));
    } else if (held != null) {
      // The finger moves the tape; this only listens to how fast.
      tape.rate += (_moved / dt - tape.rate) * (1 - exp(-dt / .035));
      _moved = 0;
      if (tape.rate.abs() < .02) tape.rate = 0;
      head(tape.at, tape.rate);
    } else {
      if (tape.run(dt)) HapticFeedback.mediumImpact();
      if (!_busy) head(tape.at, tape.rate);
    }
    final show = mode == Mode.wake && !awake && held == null && idle > 1.1;
    hint += ((show ? 1 : 0) - hint) * (1 - exp(-dt / .16));
    if (shine >= 0) shine = shine > 1 ? -1 : shine + dt / 1.1;
    for (final s in _all) {
      if (still) {
        s.jump(s.goal);
      } else {
        s.tick(dt / 2);
        s.tick(dt / 2);
      }
    }
    if (still) shine = -1;
    final now = (tape.playing, recording, tape.goal == null, watch?.call());
    if (now != _seen) {
      _seen = now;
      refresh();
    }
    notifyListeners();
  }

  /// A small tug on the reels while they wait to be turned.
  double get tug {
    if (still || hint < .01) return 0;
    final t = time % 2.4;
    return t > 1.3 ? 0 : -.34 * hint * pow(sin(pi * t / 1.3), 2).toDouble();
  }

  @override
  void dispose() {
    hush();
    ui.dispose();
    super.dispose();
  }
}
