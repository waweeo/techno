import 'package:acidease/app_state.dart';
import 'package:acidease/data/repo.dart';
import 'package:acidease/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'sample_data.dart';

final now = DateTime(2026, 12, 5, 19, 30);

/// SQLite via FFI plus the real fonts, so overflow checks match the phone (the default test font is much wider).
Future<void> setUpTestEnv() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  for (final (family, file) in [('Bricolage', 'BricolageGrotesque.ttf'), ('Figtree', 'Figtree.ttf')]) {
    await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$file'))).load();
  }
}

Future<AppState> makeApp(WidgetTester tester, {bool sample = false}) async {
  late AppState app;
  await tester.runAsync(() async {
    // sqflite_ffi shares one in-memory database across opens, so start each test from a clean one.
    final repo = await Repo.open(path: inMemoryDatabasePath);
    await repo.wipe();
    app = AppState(repo, clock: () => now);
    await app.load();
    if (sample) await seedSample(app, name: 'Ana');
  });
  return app;
}

/// Pumps [screen] on a 1080x2340 phone at 2.75x (about 393x851 dp), with a 24 dp gesture bar at the bottom.
Future<void> pump(WidgetTester tester, AppState app, Widget screen) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  tester.view.padding = const FakeViewPadding(top: 24 * 2.75, bottom: 24 * 2.75);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: app,
      child: MaterialApp(theme: buildTheme(), home: screen),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 700)); // count-ups and staggered entrances finish (under 1 s)
}

/// Fills [app] with the demo log that reproduces the Chapter 2 mockup figures (test fixture only; the app ships empty).
Future<void> seedSample(AppState app, {String? name}) async {
  await app.repo.addEntries(buildSampleEntries(app.now));
  app.entries = await app.repo.entries();
  await app.updateSettings(
    app.settings.copyWith(
      name: name ?? app.settings.name,
      flagAnswers: {...sampleFlagAnswers, ...app.settings.flagAnswers},
    ),
  );
  // Replay the mockup conversation so the Ask screen matches Figure 8.
  for (final m in sampleConversation) {
    await app.sendChat(m);
  }
}
