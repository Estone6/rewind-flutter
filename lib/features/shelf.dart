import 'package:flutter/material.dart';

import '../core/art.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'cassette_paint.dart';
import 'controls.dart';

/// Every tape, and a search through every note. Closes with what was picked.
class Shelf extends StatefulWidget {
  const Shelf({
    super.key,
    required this.store,
    required this.art,
    required this.now,
  });
  final Store store;
  final Art art;
  final Cassette now;
  @override
  State<Shelf> createState() => _ShelfState();
}

class _ShelfState extends State<Shelf> {
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _pick(Cassette t, [Clip? c]) => Navigator.pop(context, (t, c));

  @override
  Widget build(BuildContext context) {
    final words = _text.text.trim();
    final tapes = [
      for (final t in widget.store.tapes)
        if (t.clips.isNotEmpty || t == widget.now) t,
    ];
    final found = words.isEmpty
        ? const <(Cassette, Clip)>[]
        : widget.store.search(words).toList();
    final pad = EdgeInsets.fromLTRB(
      20,
      6,
      20,
      MediaQuery.paddingOf(context).bottom + 20,
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Row(
                children: [
                  RoundButton(
                    Icons.arrow_back_rounded,
                    'Back',
                    () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'All tapes',
                    style: T.title.copyWith(fontSize: 30, letterSpacing: -.9),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: PaperField(
                _text,
                hint: 'Search your notes',
                icon: Icons.search_rounded,
              ),
            ),
            Expanded(
              child: words.isEmpty
                  ? ListView.separated(
                      padding: pad,
                      itemCount: tapes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _tape(tapes[i]),
                    )
                  : found.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: Text('No note called “$words”', style: T.body),
                    )
                  : ListView.separated(
                      padding: pad,
                      itemCount: found.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _note(found[i].$1, found[i].$2),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _box(Widget child, String label, VoidCallback go) => Press(
    label: label,
    onTap: go,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    ),
  );

  Widget _tape(Cassette t) {
    final n = t.clips.length;
    return _box(
      Row(
        children: [
          SmallCassette(
            widget.art,
            color: t.color,
            label: t.label,
            share: t.seconds / 90,
            width: 150,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t == widget.now ? 'This week' : t.dates, style: T.strong),
                const SizedBox(height: 4),
                Text(
                  n == 0
                      ? 'Still blank'
                      : '$n ${n == 1 ? 'note' : 'notes'}\n${clock(t.seconds)}',
                  style: T.body.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
      '${t.label}, ${t.dates}, $n notes',
      () => _pick(t),
    );
  }

  Widget _note(Cassette t, Clip c) => _box(
    Row(
      children: [
        Container(
          width: 10,
          height: 40,
          margin: const EdgeInsets.only(left: 4, right: 14),
          decoration: BoxDecoration(
            color: plastics[t.color].mid,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.strong,
              ),
              const SizedBox(height: 3),
              Text(
                '${weekdays[c.at.weekday - 1]} ${dayMonth(c.at)}, ${t.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.body.copyWith(fontSize: 15),
              ),
            ],
          ),
        ),
        Text(clock(c.seconds), style: T.body.copyWith(fontSize: 15)),
      ],
    ),
    'Play ${c.title}',
    () => _pick(t, c),
  );
}
