import 'package:acidease/ui/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('IndicatorStrip color bars fill the strip height', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: IndicatorStrip(width: 84, height: 4)),
      ),
    );
    final boxes = tester.renderObjectList<RenderBox>(find.byType(ColoredBox));
    expect(boxes, isNotEmpty);
    for (final b in boxes) {
      expect(b.size.height, 4);
    }
  });
}
