import 'package:acidease/logic/red_flags.dart';
import 'package:acidease/logic/storage.dart';
import 'package:acidease/ui/screens/ask.dart';
import 'package:acidease/ui/screens/log_meal.dart';
import 'package:acidease/ui/screens/log_other.dart';
import 'package:acidease/ui/screens/me.dart';
import 'package:acidease/ui/screens/patterns.dart';
import 'package:acidease/ui/screens/report.dart';
import 'package:acidease/ui/screens/today.dart';
import 'package:acidease/ui/screens/warning.dart';
import 'package:acidease/ui/screens/welcome.dart';
import 'package:acidease/ui/theme.dart';
import 'package:acidease/ui/widgets/playful.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(setUpTestEnv);

  final screens = <String, Widget Function()>{
    'Welcome': () => const WelcomeScreen(),
    'Today': () => const TodayScreen(),
    'LogMeal': () => const LogMealScreen(),
    'LogSymptom': () => const LogSymptomScreen(),
    'LogSleep': () => const LogSleepScreen(),
    'LogStress': () => const LogStressScreen(),
    'Ask': () => const AskScreen(),
    'Patterns': () => const PatternsScreen(),
    'Report': () => const ReportScreen(),
    'Me': () => const MeScreen(),
    'Warning': () => WarningScreen(
      hits: detectRedFlags('It hurts to swallow and I vomited twice today'),
      original: 'It hurts to swallow and I vomited twice today',
    ),
  };

  for (final sample in [false, true]) {
    for (final e in screens.entries) {
      testWidgets('${e.key} renders without errors (${sample ? 'sample' : 'empty'} data)', (tester) async {
        final app = await makeApp(tester, sample: sample);
        await pump(tester, app, e.value());
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Patterns shows the mockup figures with sample data', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const PatternsScreen());
    expect(find.descendant(of: find.byType(CountUp), matching: find.text('13')), findsOneWidget);
    expect(find.text('Dinner after 9 PM'), findsOneWidget);
    expect(find.text('6 of 8'), findsOneWidget);
  });

  testWidgets('Patterns shows the empty state with no log', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const PatternsScreen());
    expect(find.descendant(of: find.byType(CountUp), matching: find.text('0')), findsOneWidget);
    expect(find.textContaining('Keep logging for a week'), findsOneWidget);
  });

  testWidgets('Report shows 13 / 8 / 9 and four "No" answers with sample data', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const ReportScreen());
    expect(find.text('13'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('No'), findsNWidgets(4));
    expect(find.text('Throat tightness when lying down'), findsOneWidget);
  });

  testWidgets('Ask replays the mockup conversation with the 4-of-5 card', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const AskScreen());
    expect(find.text('4 of your last 5 bad nights'), findsOneWidget);
    expect(find.text('Track throat tightness'), findsOneWidget);
  });

  testWidgets('Log meal: Save is disabled until a food is picked', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const LogMealScreen());
    FilledButton save() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save meal'));
    expect(save().onPressed, isNull);
    await tester.tap(find.text('Rice'));
    await tester.pump();
    expect(save().onPressed, isNotNull);
    expect(find.text('Dinner'), findsOneWidget); // 7:30 PM defaults to Dinner
  });

  testWidgets('Today level bar and the Me storage ring paint with real size', (tester) async {
    final app = await makeApp(tester, sample: true);
    double h(Color c) => tester
        .renderObject<RenderBox>(find.byWidgetPredicate((w) => w is ColoredBox && w.color == c).first)
        .size
        .height;
    await pump(tester, app, const TodayScreen());
    expect(h(AE.green), greaterThan(0));
    await pump(tester, app, const MeScreen());
    final ring = tester.renderObject<RenderBox>(find.byKey(const ValueKey('storage-ring')));
    expect(ring.size.width, greaterThan(80));
    expect(ring.size.height, greaterThan(80));
  });

  testWidgets('Patterns trigger bars have a colored fill', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const PatternsScreen());
    final fill = find.byWidgetPredicate((w) => w is ColoredBox && w.color == AE.red);
    expect(tester.renderObject<RenderBox>(fill.first).size.height, greaterThan(0));
  });

  testWidgets('a very long name stays on one line on Today', (tester) async {
    final app = await makeApp(tester);
    await tester.runAsync(
      () => app.updateSettings(app.settings.copyWith(name: 'Maria Clara Concepcion de los Santos-Villanueva')),
    );
    await pump(tester, app, const TodayScreen());
    final greeting = tester.widget<Text>(find.textContaining('Maria Clara'));
    expect(greeting.maxLines, 1);
    expect(greeting.overflow, TextOverflow.ellipsis);
  });

  test('formatBytes', () {
    expect(formatBytes(900), '900 B');
    expect(formatBytes(96 * 1024), '96 KB');
    expect(formatBytes((4.2 * 1024 * 1024).round()), '4.2 MB');
    expect(formatBytes(516 * 1024 * 1024), '516 MB');
  });

  test('symptom after a meal is 30 min later but never in the future', () {
    final meal = DateTime(2026, 12, 5, 12, 0);
    expect(symptomTimeAfterMeal(meal, DateTime(2026, 12, 5, 18, 0)), DateTime(2026, 12, 5, 12, 30));
    expect(symptomTimeAfterMeal(meal, DateTime(2026, 12, 5, 12, 10)), DateTime(2026, 12, 5, 12, 10));
    expect(symptomTimeAfterMeal(meal, DateTime(2026, 12, 5, 11, 0)), meal); // meal timed ahead: keep the meal time
  });

  test('defaultMealType follows the clock', () {
    expect(defaultMealType(DateTime(2026, 1, 1, 7, 10)), 'Breakfast');
    expect(defaultMealType(DateTime(2026, 1, 1, 12, 30)), 'Lunch');
    expect(defaultMealType(DateTime(2026, 1, 1, 16, 0)), 'Snack');
    expect(defaultMealType(DateTime(2026, 1, 1, 19, 30)), 'Dinner');
  });
}
