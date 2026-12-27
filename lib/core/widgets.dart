import 'package:flutter/material.dart';

import 'theme.dart';

/// Shrinks a little under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, this.onTap, this.label});
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    // With a label of its own, what is drawn inside is not read out again.
    excludeSemantics: widget.label != null,
    onTap: widget.label == null ? null : widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .96 : 1,
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    ),
  );
}

class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, this.label, this.onTap, {super.key});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    label: label,
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 21, color: C.ink),
    ),
  );
}

class GoButton extends StatelessWidget {
  const GoButton(this.text, {super.key, required this.onTap});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    child: Container(
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: C.ink,
        borderRadius: BorderRadius.circular(30),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: Text(
          text,
          key: ValueKey(text),
          style: T.strong.copyWith(color: Colors.white),
        ),
      ),
    ),
  );
}

/// Two big lines and a quiet one. New words rise in line by line.
class Words extends StatelessWidget {
  const Words(this.lines, {super.key, required this.scale, this.bodyLines});
  final int? bodyLines;
  final (String, String, String) lines;
  final double scale;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 760),
    reverseDuration: const Duration(milliseconds: 160),
    switchInCurve: Curves.linear,
    transitionBuilder: (child, a) => _Rise(a, child: child),
    layoutBuilder: (now, before) =>
        Stack(alignment: Alignment.topLeft, children: [...before, ?now]),
    child: _Lines(lines, scale, bodyLines, key: ValueKey(lines.$1)),
  );
}

class _Rise extends InheritedNotifier<Animation<double>> {
  const _Rise(Animation<double> a, {required super.child}) : super(notifier: a);
  static Animation<double> of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_Rise>()!.notifier!;
}

class _Lines extends StatelessWidget {
  const _Lines(this.lines, this.scale, this.bodyLines, {super.key});
  final int? bodyLines;
  final (String, String, String) lines;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final a = _Rise.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final leaving = a.status == AnimationStatus.reverse;
    Widget line(int i, Widget child) {
      final v = leaving
          ? a.value
          : Interval(
              .2 + i * .14,
              .72 + i * .14,
              curve: Curves.easeOutCubic,
            ).transform(a.value);
      return Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, still || leaving ? 0 : 26 * (1 - v)),
          child: child,
        ),
      );
    }

    final title = T.title.copyWith(
      fontSize: 44 * scale,
      letterSpacing: -1.6 * scale,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        line(0, Text(lines.$1, style: title)),
        line(1, Text(lines.$2, style: title)),
        SizedBox(height: 12 * scale),
        line(
          2,
          Text(
            lines.$3,
            style: T.body,
            maxLines: bodyLines,
            overflow: bodyLines == null ? null : TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
