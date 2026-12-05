import 'package:acidease/ui/screens/log_meal.dart';
import 'package:acidease/logic/red_flags.dart';
import 'package:acidease/ui/screens/log_other.dart';
import 'package:acidease/ui/screens/name_screen.dart';
import 'package:acidease/ui/screens/warning.dart';
import 'package:acidease/ui/screens/welcome.dart';
import 'package:acidease/ui/theme.dart';
import 'package:acidease/ui/widgets/common.dart';
import 'package:acidease/ui/widgets/lito_mood.dart';
import 'package:acidease/ui/widgets/log_parts.dart';
import 'package:acidease/ui/widgets/playful.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Visual polish of the log screens: each has its own color, the level picker shows Lito's faces,
/// and the main buttons squish.
void main() {
  setUpAll(setUpTestEnv);

  testWidgets('each log screen wears its own color', (tester) async {
    final app = await makeApp(tester);
    for (final (screen, color) in [
      (const LogMealScreen(), AE.orange),
      (const LogSymptomScreen(), AE.red),
      (const LogSleepScreen(), AE.violet),
      (const LogStressScreen(), AE.teal),
    ]) {
      await pump(tester, app, screen);
      expect(tester.widget<LogScaffold>(find.byType(LogScaffold)).accent, color);
    }
  });

  testWidgets('the level picker shows Lito with the face of each level', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const LogSymptomScreen());
    final faces = tester.widgetList<LitoStill>(find.byType(LitoStill)).map((f) => f.level).toList();
    expect(faces, [0, 1, 2, 3, 4]);
    expect(find.byKey(const ValueKey('level-picked')), findsNothing);
    await tester.tap(find.text('Strong'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('level-picked')), findsOneWidget);
  });

  testWidgets('the main button squishes when pressed', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const LogSleepScreen());
    final save = find.widgetWithText(PrimaryButton, 'Save sleep');
    expect(find.descendant(of: save, matching: find.byType(Bouncy)), findsOneWidget);
  });

  testWidgets('welcome eases its lines in, one after another', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const WelcomeScreen());
    // Headline, subtitle and the three bullets each rise in.
    expect(find.byType(Reveal), findsAtLeastNWidgets(5));
    expect(find.ancestor(of: find.text('Log a meal in two taps'), matching: find.byType(Reveal)), findsOneWidget);
  });

  testWidgets('warning lists each worry on its own card and the 911 card squishes', (tester) async {
    final app = await makeApp(tester);
    const said = 'It hurts to swallow and I vomited twice today';
    await pump(tester, app, WarningScreen(hits: detectRedFlags(said), original: said));
    final hits = detectRedFlags(said);
    for (final h in hits) {
      expect(find.ancestor(of: find.text(h.reason), matching: find.byType(Reveal)), findsOneWidget);
    }
    expect(find.ancestor(of: find.textContaining('Call 911 now'), matching: find.byType(Bouncy)), findsOneWidget);
  });

  testWidgets('Lito greets the name as you type it', (tester) async {
    final app = await makeApp(tester);
    await pump(tester, app, const NameScreen());
    expect(find.text("Hi! I'm Lito."), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Nice to meet you, Ana!'), findsOneWidget);
    expect(find.byType(LitoStill), findsOneWidget);
  });
}
