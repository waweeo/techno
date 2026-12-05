import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:acidease/logic/red_flags.dart';
import 'package:acidease/ui/screens/me.dart';
import 'package:acidease/ui/screens/report.dart';
import 'package:acidease/ui/screens/warning.dart';
import 'package:acidease/ui/screens/welcome.dart';
import 'package:acidease/ui/widgets/common.dart';
import 'package:acidease/ui/widgets/lito_mood.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Lito has arms with white round hands and two feet (like the 3D renders), and he replaces the 3D pictures.
void main() {
  setUpAll(setUpTestEnv);

  testWidgets('drawn Lito has white hands and blue feet', (tester) async {
    const size = 200.0; // d = 148, x0 = 26, y0 = 28
    final key = GlobalKey();
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: key,
          child: const LitoStill(level: 1, size: size),
        ),
      ),
    );
    late ByteData bytes;
    late int w;
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage();
      w = img.width;
      bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });
    List<int> px(double x, double y) {
      final i = (y.round() * w + x.round()) * 4;
      return [for (var k = 0; k < 4; k++) bytes.getUint8(i + k)];
    }

    const d = size * 0.74, x0 = (size - d) / 2, y0 = size * 0.14;
    // Left hand: below and outside the body's left edge.
    final hand = px(x0 - 0.07 * d, y0 + 1.22 * d);
    expect(hand[3], greaterThan(200), reason: 'hand is opaque');
    expect(hand[0], greaterThan(200), reason: 'hand is white');
    // Left foot: under the body's bottom edge.
    final foot = px(x0 + 0.30 * d, y0 + 1.45 * d);
    expect(foot[3], greaterThan(200), reason: 'foot is opaque');
    expect(foot[2], greaterThan(foot[0] + 60), reason: 'foot is blue');
  });

  testWidgets('screens use the drawn Lito with the right pose or prop', (tester) async {
    final app = await makeApp(tester);
    Future<LitoMood> litoOn(Widget screen) async {
      await pump(tester, app, screen);
      expect(
        find.byWidgetPredicate((w) => w is AeImage && w.name.startsWith('lito')),
        findsNothing,
        reason: '$screen still shows a 3D picture',
      );
      return tester.widget<LitoMood>(find.byType(LitoMood).first);
    }

    expect((await litoOn(const WelcomeScreen())).pose, LitoPose.wave);
    expect((await litoOn(const ReportScreen())).prop, LitoProp.clipboard);
    expect((await litoOn(const MeScreen())).prop, LitoProp.lock);
    const said = 'It hurts to swallow';
    final worried = await litoOn(WarningScreen(hits: detectRedFlags(said), original: said));
    expect(worried.level, greaterThanOrEqualTo(3));
  });
}
