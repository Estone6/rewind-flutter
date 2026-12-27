import 'package:flutter/material.dart';

import '../core/sound.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'controls.dart';
import 'counter.dart';
import 'scene.dart';
import 'stage.dart';
import 'tuner.dart';

/// Wake the tape, make it yours, say something, pick a time.
class Onboarding extends StatefulWidget {
  const Onboarding(
    this.stage, {
    super.key,
    required this.k,
    required this.top,
    required this.under,
    required this.bottom,
    required this.keys,
  });
  final StageState stage;
  final double k, top, under, bottom, keys;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  StageState get g => widget.stage;
  Scene get s => g.s;
  final _text = TextEditingController();
  int _minutes = 21 * 60;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      if (s.mode == Mode.label && _text.text != s.label) g.write(_text.text);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _said => g.now.clips.isNotEmpty;

  void _next() {
    switch (s.mode) {
      case Mode.wake:
        g.go(Mode.label);
        _text.text = s.label;
      case Mode.label:
        if (s.label.trim().isEmpty) g.write('my days');
        g.go(Mode.first);
      case Mode.first:
        s.denied && !_said ? openSettings() : g.go(Mode.remind);
      case Mode.remind:
        _finish(_minutes);
      case Mode.home:
    }
  }

  void _back() {
    if (s.mode == Mode.first) _text.text = g.now.label;
    g.go(Mode.values[s.mode.index - 1]);
  }

  Future<void> _finish(int? m) async {
    if (_asking) return;
    _asking = true;
    await g.finish(m);
    _asking = false;
  }

  (String, String, String) _words() => switch (s.mode) {
    Mode.wake when !s.awake => (
      'Turn back',
      'the days.',
      'Drag a reel round with your finger',
    ),
    Mode.wake => (
      'Your voice,',
      'kept on tape.',
      'Hold a reel to pause, or wind it back',
    ),
    Mode.label => (
      'Every week',
      'gets a tape.',
      'Pick a colour, write a label',
    ),
    Mode.first when s.recording => (
      'Go on,',
      'it’s listening.',
      'Say how today went',
    ),
    Mode.first when _said => (
      'That’s you,',
      'on tape.',
      'Your first note. It stays on this phone',
    ),
    Mode.first when s.denied => (
      'It can’t hear',
      'you yet.',
      'Allow the microphone in Settings',
    ),
    Mode.first => (
      'Say hello',
      'to your tape.',
      'Press the red button and talk',
    ),
    _ => ('One minute,', 'every day.', 'When should Rewind ask?'),
  };

  @override
  Widget build(BuildContext context) {
    final m = s.mode, w = widget;
    final typing = w.keys > 0;
    final waiting = m == Mode.wake && !s.awake;
    final talk = m == Mode.first && !_said && !(s.denied && !s.recording);
    return Stack(
      children: [
        Positioned(
          left: 24,
          right: 24,
          top: w.top + 6,
          height: 44,
          child: Row(
            children: [
              SizedBox(
                width: 90,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: m == Mode.wake
                      ? Text('Rewind', style: T.strong.copyWith(fontSize: 18))
                      : RoundButton(Icons.arrow_back_rounded, 'Back', _back),
                ),
              ),
              Expanded(
                child: Semantics(
                  label: 'Step ${m.index + 1} of 4',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          width: i == m.index ? 22 : 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i <= m.index ? C.ink : C.line,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 90,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ExcludeSemantics(child: Counter(s)),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          top: w.top + 58,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: typing ? 0 : 1,
              duration: const Duration(milliseconds: 160),
              child: Words(_words(), scale: w.k),
            ),
          ),
        ),

        // The label
        Positioned(
          left: 24,
          right: 24,
          bottom: typing ? w.keys + 14 : w.bottom + 60 + 18,
          child: Shown(
            m == Mode.label,
            child: Column(
              children: [
                Swatches(color: s.color, onPick: g.paint),
                const SizedBox(height: 18),
                PaperField(_text, hint: 'Write a label'),
              ],
            ),
          ),
        ),

        // The first note
        Positioned(
          left: 24,
          right: 24,
          top: w.under + 22,
          child: Shown(m == Mode.first && s.recording, child: Levels(s)),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: w.bottom,
          child: Shown(
            talk,
            child: Column(
              children: [
                RecordButton(s, seconds: 5),
                const SizedBox(height: 8),
                AnimatedOpacity(
                  opacity: s.recording ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: QuietButton('Not now', onTap: () => g.go(Mode.remind)),
                ),
              ],
            ),
          ),
        ),

        // The time
        Positioned(
          left: 24,
          right: 24,
          bottom: w.bottom + 48 + 60 + 20,
          child: Shown(
            m == Mode.remind,
            child: Column(
              children: [
                Text(
                  timeText(context, _minutes),
                  style: T.title.copyWith(fontSize: 48 * w.k),
                ),
                SizedBox(height: 12 * w.k),
                Tuner(
                  minutes: _minutes,
                  onChanged: (v) => setState(() => _minutes = v),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: w.bottom,
          child: Shown(
            m == Mode.remind || (m == Mode.first && s.denied && !_said),
            child: QuietButton(
              m == Mode.remind ? 'No reminder' : 'Not now',
              onTap: () => m == Mode.remind ? _finish(null) : g.go(Mode.remind),
            ),
          ),
        ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          left: 24,
          right: 24,
          bottom: waiting || talk || typing
              ? -90
              : w.bottom +
                    (m == Mode.remind || (m == Mode.first && !_said) ? 48 : 0),
          child: ExcludeSemantics(
            excluding: waiting || talk || typing,
            child: GoButton(switch (m) {
              Mode.wake => 'Get started',
              Mode.label => 'That’s my tape',
              Mode.first => _said ? 'Keep going' : 'Open Settings',
              _ => 'Remind me',
            }, onTap: _next),
          ),
        ),
      ],
    );
  }
}

/// Fades and rises in; gone and untouchable when not needed.
class Shown extends StatelessWidget {
  const Shown(this.on, {super.key, required this.child});
  final bool on;
  final Widget child;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !on,
    child: ExcludeSemantics(
      excluding: !on,
      child: ExcludeFocus(
        excluding: !on,
        child: AnimatedSlide(
          offset: Offset(0, on ? 0 : .12),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: on ? 1 : 0,
            duration: Duration(milliseconds: on ? 420 : 160),
            child: child,
          ),
        ),
      ),
    ),
  );
}
