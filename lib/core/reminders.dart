import 'package:flutter/services.dart';

import 'store.dart';

const _channel = MethodChannel('rewind/reminders');

/// The next 30 days that still need a note, at [minutes] after midnight.
/// Opening the app plans them again, so a day already recorded stays quiet.
List<DateTime> reminderDays(DateTime now, int minutes, bool doneToday) => [
  for (var i = 0; i < 30; i++)
    if (DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60)
        case final d when d.isAfter(now) && !(i == 0 && doneToday))
      d,
];

Future<void> planReminders(Store s) async {
  final now = timeNow(), m = s.remind;
  final days = m == null
      ? const <DateTime>[]
      : reminderDays(now, m, s.on(now).isNotEmpty);
  try {
    await _channel.invokeMethod<void>('set', [
      for (final d in days) [d.year, d.month, d.day, d.hour, d.minute],
    ]);
  } on MissingPluginException {
    return;
  }
}

Future<bool> askForReminders() async {
  try {
    return await _channel.invokeMethod<bool>('ask') ?? false;
  } on MissingPluginException {
    return true;
  }
}
