import 'dart:math';

/// The tape and its two reels, in centimetres and seconds.
class Tape {
  static const hub = 1.1, full = 2.45;

  /// The real speed of a cassette.
  static const speed = 4.76;
  static const _area = full * full - hub * hub;

  double at = 0;

  /// Seconds recorded, and how much fits when one reel holds it all.
  double length = 0, capacity = 60;

  /// Normal play is 1.
  double rate = 0;
  bool playing = false;

  /// Goes back and plays again when it runs out.
  bool loops = false;

  /// Winds here by itself.
  double? goal;

  /// How far each reel has turned, clockwise on screen.
  final turned = [.4, 1.9];

  /// Reel 0 takes the tape up, reel 1 gives it.
  double radius(int reel) {
    final s = (at / capacity).clamp(0.0, 1.0);
    return sqrt(hub * hub + _area * (reel == 0 ? s : 1 - s));
  }

  /// Moves the tape by [seconds]; false when it hits an end.
  bool move(double seconds) {
    final to = min(max(at + seconds, 0.0), length);
    final d = to - at;
    for (var i = 0; i < 2; i++) {
      turned[i] -= d * speed / radius(i);
    }
    at = to;
    return (d - seconds).abs() < 1e-9;
  }

  /// Turns a reel by hand by [angle], clockwise on screen.
  bool turn(int reel, double angle) => move(-angle * radius(reel) / speed);

  /// Runs on its own. True at the moment it bumps into an end.
  bool run(double dt) {
    if (goal case final g?) {
      final left = g - at;
      // Arrives when it is close, or would pass it in this step.
      if (left.abs() < .04 || (rate * dt).abs() >= left.abs()) {
        move(left);
        goal = null;
        rate = playing ? 1 : 0;
        return false;
      }
      final want = left.sign * min(left.abs() * 5 + 1.5, 45.0);
      rate += (want - rate) * (1 - exp(-dt / .09));
      move(rate * dt);
      return false;
    }
    final want = playing ? 1.0 : 0.0;
    rate += (want - rate) * (1 - exp(-dt / .3));
    if (!playing && rate.abs() < .02) rate = 0;
    if (move(rate * dt)) return false;
    final hard = rate.abs() > .5;
    if (at >= length && playing) {
      if (loops) {
        goal = 0;
      } else {
        playing = false;
      }
    }
    rate = 0;
    return hard;
  }

  void grab() => goal = null;
}
