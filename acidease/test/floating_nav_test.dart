import 'dart:ui';

import 'package:acidease/ui/screens/shell.dart';
import 'package:acidease/ui/widgets/common.dart';
import 'package:acidease/ui/widgets/lito_mood.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(setUpTestEnv);
  setUp(() => shellTab.value = 0);

  Rect navRect(WidgetTester tester) => tester.getRect(find.byKey(const ValueKey('floating-nav')));

  testWidgets('the tab bar floats: rounded, inset from the edges, above the gesture bar', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const Shell());
    final r = navRect(tester);
    final screen = tester.getSize(find.byType(Shell));
    expect(r.left, greaterThan(8));
    expect(screen.width - r.right, greaterThan(8));
    expect(screen.height - r.bottom, greaterThanOrEqualTo(24)); // clears the 24 dp gesture bar
    expect(tester.widget<Scaffold>(find.byType(Scaffold).first).extendBody, isTrue);
  });

  testWidgets('the tab bar is see-through frosted glass', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const Shell());
    final blur = find.descendant(of: find.byType(BottomNav), matching: find.byType(BackdropFilter));
    expect(blur, findsOneWidget);
    expect(tester.widget<BackdropFilter>(blur).filter, isA<ImageFilter>());
    final glass = tester.widget<Container>(
      find.descendant(
        of: find.byKey(const ValueKey('floating-nav')),
        matching: find.byKey(const ValueKey('nav-glass')),
      ),
    );
    final color = (glass.decoration! as BoxDecoration).color!;
    expect(color.a, lessThan(0.95));
    expect(color.a, greaterThan(0.4));
  });

  // Content scrolls behind the bar, but the end of every tab can still be reached above it.
  for (final (tab, last) in [(0, 'Heartburn'), (3, 'Share'), (4, 'Delete all my data')]) {
    testWidgets('tab $tab: "$last" can scroll fully above the floating bar', (tester) async {
      final app = await makeApp(tester, sample: true);
      await pump(tester, app, const Shell());
      shellTab.value = tab;
      await tester.pump();
      final list = find.descendant(of: find.byType(IndexedStack), matching: find.byType(Scrollable)).first;
      final all = find.textContaining(last, findRichText: true);
      await tester.dragUntilVisible(all, list, const Offset(0, -300)); // the item may start off screen
      final target = all.last;
      await tester.drag(list, const Offset(0, -3000));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getRect(target).bottom, lessThanOrEqualTo(navRect(tester).top));
    });
  }

  testWidgets('hidden tabs are paused, so Lito does not animate off-screen', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const Shell());
    // Lito appears on every tab; only the one on the open tab may tick.
    int ticking() =>
        find.byType(LitoMood, skipOffstage: false).evaluate().where((e) => TickerMode.valuesOf(e).enabled).length;
    expect(find.byType(LitoMood, skipOffstage: false).evaluate().length, greaterThanOrEqualTo(3));
    expect(ticking(), 1); // Today
    shellTab.value = 4;
    await tester.pump();
    expect(ticking(), 1); // only Me's own Lito (with the lock); Today's is paused
  });

  testWidgets('Ask: the message box sits above the floating bar', (tester) async {
    final app = await makeApp(tester, sample: true);
    await pump(tester, app, const Shell());
    shellTab.value = 2;
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(navRect(tester).top));
  });
}
