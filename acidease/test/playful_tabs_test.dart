import 'package:acidease/ui/screens/ask.dart';
import 'package:acidease/ui/screens/me.dart';
import 'package:acidease/ui/screens/patterns.dart';
import 'package:acidease/ui/screens/report.dart';
import 'package:acidease/ui/screens/today.dart';
import 'package:acidease/ui/screens/warning.dart';
import 'package:acidease/ui/widgets/lito_mood.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Interactions added by the playful redesign. Screens with Lito never settle, so pump fixed times.
void main() {
  setUpAll(setUpTestEnv);

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
  }

  group('Today', () {
    testWidgets('shows the logging streak', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const TodayScreen());
      expect(find.text('27-day streak'), findsOneWidget);
    });

    testWidgets('swipe an entry away, then Undo brings it back', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(
        tester,
        app,
        const Scaffold(body: TodayScreen()),
      ); // in the app, the Shell's Scaffold shows the snackbar
      final before = app.entries.length;
      final row = find.byKey(const ValueKey('timeline-0'));
      await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
      await tester.drag(row, const Offset(-500, 0));
      await settle(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); // let SQLite finish
      await settle(tester);
      expect(app.entries.length, before - 1);
      await tester.tap(find.text('Undo'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await settle(tester);
      expect(app.entries.length, before);
      await tester.pump(const Duration(seconds: 5)); // let the snackbar time out
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('tapping the dinner card opens the time wheel', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const TodayScreen());
      await tester.tap(find.byKey(const ValueKey('dinner-card')));
      await settle(tester);
      expect(find.text('Save'), findsOneWidget);
      expect(find.textContaining('Bedtime is 2½ hours later'), findsOneWidget);
    });
  });

  group('Patterns', () {
    testWidgets('Lito wears the 4-week mood and a calendar day opens its log', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const PatternsScreen());
      await settle(tester);
      expect(tester.widget<LitoMood>(find.byType(LitoMood)).level, 2); // 13 days → Medium
      await tester.tap(find.byKey(const ValueKey('cal-25'))); // yesterday (Friday); today, Saturday, is cell 26
      await settle(tester);
      expect(find.text('Friday, 4 Dec'), findsOneWidget);
      expect(find.textContaining('Heartburn'), findsWidgets);
    });

    testWidgets('a trigger expands, and "Try it for a week" starts an experiment', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const PatternsScreen());
      await settle(tester);
      final card = find.byKey(const ValueKey('trigger-late_dinner'));
      await tester.tap(card);
      await settle(tester);
      final go = find.text('Try it for a week');
      await tester.ensureVisible(go);
      await settle(tester);
      await tester.tap(go);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await settle(tester);
      expect(app.settings.experimentKey, 'late_dinner');
      await tester.scrollUntilVisible(find.text('Day 1 of 7'), -300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Day 1 of 7'), findsOneWidget);
    });
  });

  group('Ask', () {
    testWidgets('a quick reply sends, Lito types, then answers', (tester) async {
      final app = await makeApp(tester);
      await pump(tester, app, const AskScreen());
      await tester.tap(find.text('I have heartburn'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('I have heartburn'), findsOneWidget); // now as the user's bubble
      expect(find.byKey(const ValueKey('typing')), findsOneWidget);
      await settle(tester);
      expect(find.byKey(const ValueKey('typing')), findsNothing);
      expect(find.textContaining('throat or your chest'), findsOneWidget);
      expect(find.text('Throat only. No to the rest.'), findsOneWidget); // replies follow the conversation
    });
  });

  group('Report', () {
    testWidgets('tapping a number lists the days behind it', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const ReportScreen());
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('stat-heartburn')));
      await settle(tester);
      expect(find.text('13 days with heartburn'), findsOneWidget);
      expect(find.byKey(const ValueKey('day-row'), skipOffstage: false), findsNWidgets(13));
    });

    testWidgets('answering a warning sign updates it; Yes opens the warning screen', (tester) async {
      final app = await makeApp(tester);
      await pump(tester, app, const ReportScreen());
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('flag-stool')));
      await settle(tester);
      await tester.tap(find.text('No, not in 30 days'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await settle(tester);
      expect(app.settings.flagAnswers['stool'], false);
      await tester.tap(find.byKey(const ValueKey('flag-swallow')));
      await settle(tester);
      await tester.tap(find.text('Yes'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await settle(tester);
      expect(app.settings.flagAnswers['swallow'], true);
      expect(find.byType(WarningScreen), findsOneWidget);
    });
  });

  group('Me', () {
    testWidgets('the name can be changed', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const MeScreen());
      await tester.tap(find.byKey(const ValueKey('edit-name')));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Bea');
      await tester.tap(find.text('Save'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await settle(tester);
      expect(app.settings.name, 'Bea');
      expect(find.text('Hi, Bea'), findsOneWidget);
    });

    testWidgets('storage shows as a ring', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const MeScreen());
      expect(find.byKey(const ValueKey('storage-ring')), findsOneWidget);
    });
  });
}
