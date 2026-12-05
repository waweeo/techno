import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'data/repo.dart';
import 'logic/reminder.dart';
import 'ui/screens/shell.dart';
import 'ui/screens/welcome.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState(await Repo.open());
  await app.load();
  await Reminder.init();
  app.onSettingsChanged = (s) => Reminder.apply(s);
  runApp(ChangeNotifierProvider.value(value: app, child: const AcidEaseApp()));
}

class AcidEaseApp extends StatelessWidget {
  const AcidEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final onboarded = context.select<AppState, bool>((a) => a.settings.onboarded);
    return MaterialApp(
      title: 'AcidEase',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Keyed so that "Delete all my data" (onboarded → false) returns to Welcome with a fresh navigator.
      home: KeyedSubtree(key: ValueKey(onboarded), child: onboarded ? const Shell() : const WelcomeScreen()),
    );
  }
}
