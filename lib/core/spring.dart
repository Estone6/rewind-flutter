import 'dart:ui';

/// A number that follows its goal like a weight on a spring.
class Spring {
  Spring(this.x, {this.k = 150, this.c = 19}) : goal = x;
  double x, goal, v = 0;
  double k, c;
  void tick(double dt) {
    v += ((goal - x) * k - v * c) * dt;
    x += v * dt;
  }

  void jump(double to) {
    x = goal = to;
    v = 0;
  }
}

class Spring2 {
  Spring2({double k = 150, double c = 19})
    : a = Spring(0, k: k, c: c),
      b = Spring(0, k: k, c: c);
  final Spring a, b;
  Offset get at => Offset(a.x, b.x);
  set goal(Offset o) {
    a.goal = o.dx;
    b.goal = o.dy;
  }

  void jump(Offset o) {
    a.jump(o.dx);
    b.jump(o.dy);
  }

  void tick(double dt) {
    a.tick(dt);
    b.tick(dt);
  }
}
