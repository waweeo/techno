import 'package:acidease/logic/storage.dart';
import 'package:acidease/ui/screens/name_screen.dart';
import 'package:acidease/ui/screens/patterns.dart';
import 'package:acidease/ui/screens/today.dart';
import 'package:acidease/ui/widgets/common.dart';
import 'package:acidease/ui/widgets/lito_mood.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// The app ships without demo data: a new user starts with an empty log.
void main() {
  setUpAll(setUpTestEnv);

  testWidgets('setup offers no sample data and leaves the log empty', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const NameScreen());
    expect(find.textContaining('sample', findRichText: true), findsNothing);
    expect(find.textContaining('Sample', findRichText: true), findsNothing);

    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Continue'));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 300));

    expect(app.settings.name, 'Ana');
    expect(app.settings.onboarded, isTrue);
    expect(app.entries, isEmpty);
    expect(app.chat, isEmpty);
  });

  testWidgets('an empty Patterns tab does not call it a calm month', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const PatternsScreen());
    expect(find.textContaining('calm month'), findsNothing);
    expect(find.textContaining('Nothing logged yet'), findsOneWidget);
  });

  testWidgets('empty states show the drawn Lito, not a boxed picture', (tester) async {
    final app = await makeApp(tester);
    for (final screen in [const TodayScreen(), const PatternsScreen()]) {
      await pump(tester, app, screen);
      expect(find.byType(AeImage), findsNothing, reason: '$screen');
      expect(find.byType(LitoStill), findsOneWidget, reason: '$screen');
    }
  });

  test('space used: the listed parts add up to the total', () {
    const s = StorageSizes(191 << 20, 96 << 20, 32 << 10);
    expect(s.app + s.files + s.log, s.total);
    expect(s.files, (96 << 20) - (32 << 10));
    // Off Android only the log is known: no other files.
    expect(const StorageSizes(0, 4096, 4096).files, 0);
  });
}
