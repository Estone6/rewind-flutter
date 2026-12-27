import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'scene.dart';

/// The three rolling digits of a tape deck.
class Counter extends StatelessWidget {
  const Counter(this.s, {super.key});
  final Scene s;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      decoration: BoxDecoration(
        color: C.ink,
        borderRadius: BorderRadius.circular(9),
      ),
      child: ListenableBuilder(
        listenable: s,
        builder: (_, _) {
          final n = s.tape.at * 10;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final unit in const [100, 10, 1]) _drum(n, unit),
            ],
          );
        },
      ),
    ),
  );

  Widget _drum(double n, int unit) {
    // A drum turns only while the one to its right goes from 9 to 0.
    final whole = n ~/ unit;
    final part = unit == 1 ? n % 1 : ((n % unit) - (unit - 1)).clamp(0.0, 1.0);
    Widget digit(int d, double y) => Transform.translate(
      offset: Offset(0, y * 24),
      child: Center(
        child: Text(
          '${d % 10}',
          style: T.strong.copyWith(
            color: unit == 1 ? C.ink : Colors.white,
            fontSize: 16,
          ),
        ),
      ),
    );
    return Container(
      width: 19,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: unit == 1 ? C.tape : const Color(0xFF2B2E36),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [digit(whole, -part), digit(whole + 1, 1 - part)],
      ),
    );
  }
}
