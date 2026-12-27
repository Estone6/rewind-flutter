import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'features/stage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = Store(await SharedPreferences.getInstance());
  // flutter run --dart-define=SAMPLE=true shows made-up tapes.
  if (const bool.fromEnvironment('SAMPLE')) store.fillSample();
  runApp(RewindApp(store: store));
}

class RewindApp extends StatelessWidget {
  const RewindApp({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rewind',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      scaffoldBackgroundColor: C.page,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    ),
    builder: (_, child) => AnnotatedRegion(
      value: SystemUiOverlayStyle.dark,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: child!,
      ),
    ),
    home: Stage(store: store),
  );
}
