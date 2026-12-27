import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/art.dart';
import '../core/reminders.dart';
import '../core/sound.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'cassette_paint.dart';
import 'controls.dart';
import 'home.dart';
import 'onboarding.dart';
import 'scene.dart';
import 'shelf.dart';
import 'tuner.dart';

/// Holds the cassette. The words and buttons change around it.
class Stage extends StatefulWidget {
  const Stage({super.key, required this.store});
  final Store store;
  @override
  State<Stage> createState() => StageState();
}

class StageState extends State<Stage> with SingleTickerProviderStateMixin {
  final art = Art.draw();
  late final s = Scene(art);
  Store get store => widget.store;
  late final Ticker _ticker;
  late final AppLifecycleListener _life;
  Duration _last = Duration.zero;

  late Cassette now = store.week(timeNow());

  /// The tape in the player.
  late Cassette current = now;

  @override
  void initState() {
    super.initState();
    s
      ..onRecorded = _keep
      ..watch = () => current.clipAt(s.tape.at);
    if (store.ready) {
      s.mode = Mode.home;
      _put(now);
    } else {
      loadTape([('tune#0', 128 / 3)]);
      s.tape
        ..length = 128 / 3
        ..at = 3
        ..capacity = 128 / 3
        ..loops = true;
      s.room = 128 / 3;
    }
    planReminders(store);
    _ticker = createTicker((t) {
      s.tick((t - _last).inMicroseconds / 1e6);
      _last = t;
    })..start();
    _life = AppLifecycleListener(
      onInactive: () {
        s.stop();
        s.hush();
        _ticker.muted = true;
      },
      onResume: () {
        _ticker.muted = false;
        _newWeek();
        planReminders(store);
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    s.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _life.dispose();
    _ticker.dispose();
    s.dispose();
    super.dispose();
  }

  /// On Monday a fresh tape is waiting.
  void _newWeek() {
    final w = store.week(timeNow());
    if (w == now) return;
    final showed = current == now;
    now = w;
    if (showed && s.mode == Mode.home) open(w);
    s.refresh();
  }

  Future<void> _put(Cassette t, {Clip? play}) async {
    current = t;
    s
      ..color = t.color
      ..label = t.label
      ..room = max(90, t.seconds);
    s.tape
      ..loops = false
      ..playing = false
      ..goal = null
      ..rate = 0
      ..length = t.seconds
      ..at = play == null ? t.seconds : t.start(play);
    s
      ..hush()
      ..refresh();
    await _load(t);
    if (play != null && current == t && mounted) s.playFrom(t.start(play));
  }

  Future<void> _load(Cassette t) =>
      loadTape([for (final c in t.clips) (c.file, c.seconds)]);

  void open(Cassette t, {Clip? play}) {
    if (s.recording) return;
    if (t == current) {
      if (play != null) s.playFrom(t.start(play));
      return;
    }
    s.insert();
    _put(t, play: play);
  }

  /// New notes always go on this week's tape.
  Future<void> record() async {
    if (s.recording) return s.stop();
    _newWeek();
    if (current != now) {
      s.insert();
      await _put(now);
    }
    await s.record(60);
  }

  Future<void> _keep(String file, double seconds) async {
    final at = timeNow();
    final first = s.mode == Mode.first;
    final c = Clip(at, seconds, file, first ? 'My first note' : titleFor(at));
    current.clips.add(c);
    store.save();
    s.room = first ? 12 : max(90, current.seconds);
    planReminders(store);
    await _load(current);
    // Hear it straight away the first time; after that, when you want to.
    if (first) s.playFrom(0);
  }

  // ---- onboarding ----
  void go(Mode m) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (s.recording) return;
    setState(() => s.mode = m);
    switch (m) {
      case Mode.wake:
        s.label = 'our summer';
        s.room = 128 / 3;
        s.tape.playing = true;
      case Mode.label:
        if (now.label == dayMonth(now.monday)) now.label = 'my days';
        _tune();
        s
          ..color = now.color
          ..label = now.label;
        s.tape
          ..playing = false
          ..goal = 0;
      case Mode.first:
        store.save();
        _put(now);
        s.room = 12;
      case Mode.remind:
        s.tape.playing = false;
      case Mode.home:
        s.room = max(90, now.seconds);
    }
    s.refresh();
  }

  /// Back from the first note, the tune is on the tape again.
  void _tune() {
    if (s.tape.loops) return;
    loadTape([('tune#0', 128 / 3)]);
    s.room = 128 / 3;
    s.tape
      ..loops = true
      ..length = 128 / 3
      ..at = 0;
  }

  Future<void> finish(int? minutes) async {
    final ok = minutes != null && await askForReminders();
    store
      ..remind = ok ? minutes : null
      ..ready = true
      ..save();
    planReminders(store);
    if (mounted) go(Mode.home);
  }

  void write(String label) {
    s.label = current.label = label;
    s.refresh();
  }

  void paint(int color) {
    s.color = current.color = color;
    s.shine = 0;
    s.refresh();
  }

  // ---- sheets ----
  Future<void> editTape() async {
    if (s.recording) return;
    final text = TextEditingController(text: current.label);
    await showSheet<void>(
      context,
      StatefulBuilder(
        builder: (c, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Label and colour', style: T.title.copyWith(fontSize: 28)),
            const SizedBox(height: 20),
            ListenableBuilder(
              listenable: s,
              builder: (_, _) => Center(
                child: SmallCassette(
                  art,
                  color: s.color,
                  label: s.label,
                  share: s.tape.at / s.tape.capacity,
                  width: 220,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Swatches(color: current.color, onPick: (i) => set(() => paint(i))),
            const SizedBox(height: 16),
            PaperField(
              text..addListener(() => write(text.text)),
              hint: 'Label',
            ),
            const SizedBox(height: 16),
            GoButton('Done', onTap: () => Navigator.pop(c)),
          ],
        ),
      ),
    );
    if (current.label.trim().isEmpty) write(dayMonth(current.monday));
    store.save();
  }

  Future<void> rename(Clip clip) async {
    final text = TextEditingController(text: clip.title);
    text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: text.text.length,
    );
    final name = await showSheet<String>(
      context,
      Builder(
        builder: (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name this note', style: T.title.copyWith(fontSize: 28)),
            const SizedBox(height: 6),
            Text('You can search for it later', style: T.body),
            const SizedBox(height: 18),
            PaperField(
              text,
              hint: 'Name',
              auto: true,
              most: 40,
              onDone: () => Navigator.pop(c, text.text),
            ),
            const SizedBox(height: 16),
            GoButton('Save', onTap: () => Navigator.pop(c, text.text)),
          ],
        ),
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    clip.title = name.trim();
    store.save();
    s.refresh();
  }

  Future<void> delete(Clip clip) async {
    s.tape.playing = false;
    final yes = await showSheet<bool>(
      context,
      Builder(
        builder: (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Erase this note?', style: T.title.copyWith(fontSize: 28)),
            const SizedBox(height: 6),
            Text('“${clip.title}” can’t be brought back.', style: T.body),
            const SizedBox(height: 22),
            GoButton('Erase', onTap: () => Navigator.pop(c, true)),
            QuietButton('Keep it', onTap: () => Navigator.pop(c)),
          ],
        ),
      ),
    );
    if (yes != true) return;
    final at = current.start(clip);
    store.remove(current, clip);
    s.tape
      ..goal = null
      ..rate = 0
      ..length = current.seconds
      ..at = min(at, current.seconds);
    s.room = max(90, current.seconds);
    planReminders(store);
    s.refresh();
    await _load(current);
  }

  Future<void> editReminder() async {
    var minutes = store.remind ?? 21 * 60;
    final pick = await showSheet<int>(
      context,
      StatefulBuilder(
        builder: (c, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily reminder', style: T.title.copyWith(fontSize: 28)),
            const SizedBox(height: 6),
            Text('Only on days without a note', style: T.body),
            const SizedBox(height: 18),
            Center(
              child: Text(
                timeText(c, minutes),
                style: T.title.copyWith(fontSize: 52),
              ),
            ),
            const SizedBox(height: 14),
            Tuner(minutes: minutes, onChanged: (m) => set(() => minutes = m)),
            const SizedBox(height: 18),
            GoButton('Remind me', onTap: () => Navigator.pop(c, minutes)),
            if (store.remind != null)
              QuietButton('Turn off', onTap: () => Navigator.pop(c, -1)),
          ],
        ),
      ),
    );
    if (pick == null) return;
    final ok = pick >= 0 && await askForReminders();
    store
      ..remind = ok ? pick : null
      ..save();
    planReminders(store);
    s.refresh();
    if (pick >= 0 && !ok && mounted) {
      await showSheet<void>(
        context,
        Builder(
          builder: (c) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Notifications are off',
                style: T.title.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 6),
              Text('Allow them in Settings to be reminded.', style: T.body),
              const SizedBox(height: 22),
              GoButton(
                'Open Settings',
                onTap: () {
                  Navigator.pop(c);
                  openSettings();
                },
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> openShelf() async {
    if (s.recording) return;
    s.tape
      ..playing = false
      ..rate = 0;
    head(s.tape.at, 0); // nothing ticks under the shelf to slow it down
    final pick = await Navigator.push(
      context,
      MaterialPageRoute<(Cassette, Clip?)>(
        builder: (_) => Shelf(store: store, art: art, now: now),
      ),
    );
    if (pick == null) return;
    final (tape, clip) = pick;
    // An old tape starts by itself, like one pushed into a car radio.
    open(tape, play: clip ?? (tape == now ? null : tape.clips.firstOrNull));
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final keys = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, box) {
          final k = (box.maxHeight / 844).clamp(.78, 1.12).toDouble();
          final bottom = max(pad.bottom, 16.0);
          final head = pad.top + 58;
          final mid = box.maxWidth / 2;
          final side = min((box.maxWidth - 28) / 10.04, 44 * k);
          final top = head + 150 * k;
          if (s.mode == Mode.wake) {
            final end = box.maxHeight - bottom - 80;
            s.pose(
              Offset(mid, (top + end) / 2 + (s.awake ? 0 : 26)),
              min((box.maxWidth - 36) / 6.38, (end - top) / 10.04),
              side: false,
            );
          } else {
            final y = s.mode == Mode.home
                ? pad.top + 74
                : (keys > 0 ? head : top);
            // What stands under the cassette; on a short phone it makes room.
            final below = switch (s.mode) {
              Mode.label when keys > 0 => keys + 14 + 58 + 18 + 48,
              Mode.label => bottom + 78 + 58 + 18 + 48,
              Mode.remind => bottom + 128 + 104 + 64 * k,
              _ => 0.0,
            };
            final fits = (box.maxHeight - below - 12 - y) / 6.38;
            final size = min(side, fits);
            s.pose(Offset(mid, y + 3.19 * size), size, side: true);
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label: 'Cassette, ${s.label}',
                onIncrease: () => s.wind(5),
                onDecrease: () => s.wind(-5),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanDown: (d) => s.down(d.localPosition),
                  onPanUpdate: (d) => s.drag(d.localPosition),
                  onPanEnd: (_) => s.up(),
                  onPanCancel: s.up,
                  onTapUp: (d) {
                    s.up();
                    if (s.mode == Mode.home && s.onLabel(d.localPosition)) {
                      editTape();
                    } else if (s.mode == Mode.label) {
                      FocusScope.of(context).unfocus();
                    }
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: CassettePaint(s),
                      size: Size.infinite,
                    ),
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: s.ui,
                builder: (_, _) {
                  // Waking up moves the cassette to make room for the button.
                  if (s.mode == Mode.wake && s.awake) {
                    final end = box.maxHeight - bottom - 80;
                    s.pose(Offset(mid, (top + end) / 2), s.cmGoal, side: false);
                  }
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    child: s.mode == Mode.home
                        ? Home(
                            this,
                            key: const ValueKey('home'),
                            top: pad.top,
                            under: pad.top + 74 + 6.38 * side + 18,
                            bottom: bottom,
                          )
                        : Onboarding(
                            this,
                            key: const ValueKey('steps'),
                            k: k,
                            top: pad.top,
                            under: top + 6.38 * side,
                            bottom: bottom,
                            keys: keys,
                          ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class QuietButton extends StatelessWidget {
  const QuietButton(this.text, {super.key, required this.onTap});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    child: Container(
      height: 48,
      alignment: Alignment.center,
      child: Text(text, style: T.strong.copyWith(color: C.soft)),
    ),
  );
}
