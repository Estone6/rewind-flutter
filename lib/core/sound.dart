import 'package:flutter/services.dart';

const _channel = MethodChannel('rewind/tape');
bool _quiet = true;

Future<T?> _ask<T>(String method, [Object? args]) async {
  try {
    return await _channel.invokeMethod<T>(method, args);
  } on MissingPluginException {
    return null; // in tests
  }
}

/// Tells the tape head where the tape is, in seconds, and how fast it moves.
/// 1 is normal speed, below 0 is backwards.
void head(double at, double speed) {
  if (speed.abs() < .01) {
    if (_quiet) return;
    speed = 0;
  }
  _quiet = speed == 0;
  _ask<void>('move', [at, speed]);
}

/// Puts these recordings on the tape: file names and lengths.
Future<void> loadTape(List<(String, double)> clips) => _ask<int>('load', [
  for (final (file, seconds) in clips) {'file': file, 'seconds': seconds},
]);

enum Mic { on, denied, failed }

Future<Mic> startRecording(String file) async =>
    switch (await _ask<String>('record', file)) {
      'on' => Mic.on,
      'denied' => Mic.denied,
      _ => Mic.failed,
    };

/// Seconds recorded.
Future<double> stopRecording() async => await _ask<double>('stop') ?? 0;

/// How loud it is right now, 0 to 1.
Future<double> loudness() async {
  final db = await _ask<double>('level') ?? -60;
  return ((db + 50) / 42).clamp(0.0, 1.0);
}

Future<void> deleteFiles(List<String> files) => _ask<void>('delete', files);
Future<void> openSettings() => _ask<void>('settings');
