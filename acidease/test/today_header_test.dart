import 'package:acidease/ui/screens/today.dart';
import 'package:acidease/ui/widgets/lito_mood.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(setUpTestEnv);

  int shownLevel(WidgetTester tester) => tester.widget<LitoMood>(find.byType(LitoMood)).level;

  testWidgets('Lito on Today shows the face for the reading', (tester) async {
    final app = await makeApp(tester, sample: true); // sample reading = Mild
    await pump(tester, app, const TodayScreen());
    expect(shownLevel(tester), 1);
    final empty = await makeApp(tester);
    await pump(tester, empty, const TodayScreen());
    expect(shownLevel(tester), 0);
  });

  testWidgets('tapping Lito makes him talk, and the next tap says something else', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const TodayScreen());
    expect(find.byKey(const ValueKey('lito-bubble')), findsNothing);
    await tester.tap(find.byType(LitoMood));
    await tester.pump(const Duration(milliseconds: 400));
    final bubble = find.byKey(const ValueKey('lito-bubble'));
    expect(bubble, findsOneWidget);
    final first = tester.widget<Text>(find.descendant(of: bubble, matching: find.byType(Text))).data;
    await tester.tap(find.byType(LitoMood));
    await tester.pump(const Duration(milliseconds: 400));
    final second = tester.widget<Text>(find.descendant(of: bubble, matching: find.byType(Text))).data;
    expect(second, isNot(first));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('lito-bubble')), findsNothing); // goes away by itself
  });

  testWidgets('tapping a level on the bar previews that face, then returns to the reading', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const TodayScreen());
    await tester.tap(find.text('Severe'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(shownLevel(tester), 4);
    expect(find.text('Mild'), findsWidgets); // the reading itself does not change
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(shownLevel(tester), 1);
  });
}
