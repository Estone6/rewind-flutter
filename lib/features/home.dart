import 'dart:math';

import 'package:flutter/material.dart';

import '../core/art.dart';
import '../core/sound.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'cassette_paint.dart';
import 'controls.dart';
import 'counter.dart';
import 'scene.dart';
import 'stage.dart';
import 'tuner.dart';

/// The week in the player: its days, the note being played, and the buttons.
class Home extends StatelessWidget {
  const Home(
    this.g, {
    super.key,
    required this.top,
    required this.under,
    required this.bottom,
  });
  final StageState g;
  final double top, under, bottom;
  Scene get s => g.s;

  @override
  Widget build(BuildContext context) {
    final t = g.current, here = t == g.now;
    final n = t.clips.length;
    final clip = t.clipAt(s.tape.at);
    final year = here ? g.store.yearAgo(timeNow()) : null;
    return Stack(
      children: [
        Positioned(
          left: 24,
          right: 20,
          top: top + 4,
          height: 56,
          child: Row(
            children: [
              if (!here) ...[
                RoundButton(
                  Icons.arrow_back_rounded,
                  'Back to this week',
                  () => g.open(g.now),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      here ? 'This week' : t.dates,
                      maxLines: 1,
                      style: T.title.copyWith(
                        fontSize: here ? 30 : 22,
                        letterSpacing: -.9,
                      ),
                    ),
                    Text(
                      n == 0
                          ? t.dates
                          : '$n ${n == 1 ? 'note' : 'notes'}, ${clock(t.seconds)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.body.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
              RoundButton(
                g.store.remind == null
                    ? Icons.notifications_off_outlined
                    : Icons.notifications_none_rounded,
                g.store.remind == null
                    ? 'Reminder, off'
                    : 'Reminder, ${timeText(context, g.store.remind!)}',
                g.editReminder,
              ),
              const SizedBox(width: 10),
              RoundButton(Icons.search_rounded, 'All tapes', g.openShelf),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: under,
          bottom: bottom + 84 + 12,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: s.recording
                ? _Listening(s, key: const ValueKey('rec'))
                : ListView(
                    key: ValueKey(t.monday),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    children: [
                      _Days(g, clip),
                      const SizedBox(height: 12),
                      if (s.denied)
                        const _NoMic()
                      else if (clip == null)
                        const _Empty()
                      else
                        _Note(g, clip),
                      if (year != null) ...[
                        const SizedBox(height: 12),
                        _YearAgo(g, year.$1, year.$2),
                      ],
                    ],
                  ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: bottom,
          height: 84,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedOpacity(
                    opacity: n == 0 || s.recording ? .35 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: Press(
                      label: s.tape.playing ? 'Pause' : 'Play',
                      onTap: n == 0 || s.recording ? null : s.toggle,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: const BoxDecoration(
                          color: C.ink,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          s.tape.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              RecordButton(s, seconds: 60, onTap: g.record),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ExcludeSemantics(child: Counter(s)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Widget _card(Widget child, {EdgeInsets? pad}) => Container(
  padding: pad ?? const EdgeInsets.all(18),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
  ),
  child: child,
);

class _Days extends StatelessWidget {
  const _Days(this.g, this.clip);
  final StageState g;
  final Clip? clip;

  @override
  Widget build(BuildContext context) {
    final t = g.current, today = dayOf(timeNow());
    return _card(
      pad: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(
                builder: (_) {
                  final m = t.monday;
                  final day = DateTime(m.year, m.month, m.day + i);
                  final clips = [
                    for (final c in t.clips)
                      if (dayOf(c.at) == day) c,
                  ];
                  final sum = clips.fold(0.0, (a, c) => a + c.seconds);
                  final on = clip != null && dayOf(clip!.at) == day;
                  final now = day == today;
                  return Press(
                    label:
                        '${weekdays[i]}, '
                        '${clips.isEmpty ? 'no note' : 'play ${clips.first.title}'}',
                    onTap: clips.isEmpty
                        ? null
                        : () => g.s.playFrom(t.start(clips.first)),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 46,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              width: 22,
                              height: clips.isEmpty
                                  ? 6
                                  : 12 + 34 * sqrt(min(1, sum / 60)),
                              decoration: BoxDecoration(
                                color: clips.isEmpty
                                    ? C.line
                                    : (on ? C.ink : plastics[t.color].mid),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: now ? C.red : null,
                          ),
                          child: Text(
                            weekdays[i][0],
                            style: T.strong.copyWith(
                              fontSize: 14,
                              color: now
                                  ? Colors.white
                                  : (clips.isEmpty ? C.soft : C.ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.g, this.clip);
  final StageState g;
  final Clip clip;

  @override
  Widget build(BuildContext context) {
    final start = g.current.start(clip);
    final when = TimeOfDay.fromDateTime(clip.at);
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      layoutBuilder: (a, b) => Stack(children: [...b, ?a]),
                      child: Text(
                        clip.title,
                        key: ValueKey((clip, clip.title)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.title.copyWith(
                          fontSize: 23,
                          letterSpacing: -.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${weekdays[clip.at.weekday - 1]}, '
                      '${timeText(context, when.hour * 60 + when.minute)}',
                      style: T.body.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
              _small(Icons.edit_outlined, 'Rename', () => g.rename(clip)),
              _small(
                Icons.delete_outline_rounded,
                'Erase',
                () => g.delete(clip),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: g.s,
            builder: (_, _) {
              final at = (g.s.tape.at - start).clamp(0.0, clip.seconds);
              return Row(
                children: [
                  SizedBox(width: 40, child: Text(clock(at), style: _digits)),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: at / clip.seconds,
                        minHeight: 6,
                        color: C.red,
                        backgroundColor: C.page,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      clock(clip.seconds),
                      textAlign: TextAlign.right,
                      style: _digits,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static final _digits = T.body.copyWith(
    fontSize: 14,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  Widget _small(IconData i, String label, VoidCallback go) => Press(
    label: label,
    onTap: go,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Icon(i, size: 22, color: C.soft),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A blank tape',
          style: T.title.copyWith(fontSize: 23, letterSpacing: -.6),
        ),
        const SizedBox(height: 4),
        Text(
          'Press the red button and talk for up to a minute',
          style: T.body.copyWith(fontSize: 15),
        ),
      ],
    ),
  );
}

class _NoMic extends StatelessWidget {
  const _NoMic();
  @override
  Widget build(BuildContext context) => Press(
    onTap: openSettings,
    child: _card(
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'It can’t hear you',
                  style: T.title.copyWith(fontSize: 23, letterSpacing: -.6),
                ),
                const SizedBox(height: 4),
                Text(
                  'Allow the microphone in Settings',
                  style: T.body.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, color: C.ink),
        ],
      ),
    ),
  );
}

class _YearAgo extends StatelessWidget {
  const _YearAgo(this.g, this.tape, this.clip);
  final StageState g;
  final Cassette tape;
  final Clip clip;
  @override
  Widget build(BuildContext context) => Press(
    label: 'A year ago today, play ${clip.title}',
    onTap: () => g.open(tape, play: clip),
    child: _card(
      pad: const EdgeInsets.fromLTRB(14, 14, 18, 14),
      Row(
        children: [
          SmallCassette(
            g.art,
            color: tape.color,
            label: tape.label,
            share: .7,
            width: 92,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A year ago today', style: T.body.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  clip.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.strong,
                ),
              ],
            ),
          ),
          const Icon(Icons.play_arrow_rounded, color: C.ink, size: 28),
        ],
      ),
    ),
  );
}

class _Listening extends StatelessWidget {
  const _Listening(this.s, {super.key});
  final Scene s;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ListenableBuilder(
          listenable: s,
          builder: (_, _) => Text(
            clock(s.most - s.said),
            style: T.title.copyWith(
              fontSize: 56,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text('left on this note', style: T.body),
        const SizedBox(height: 18),
        Levels(s, height: 56),
      ],
    ),
  );
}
