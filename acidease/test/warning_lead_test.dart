import 'package:acidease/logic/red_flags.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vomiting blood is one warning sign, not also plain vomiting', () {
    for (final text in ['I vomited blood', 'threw up blood today', 'nagsuka ng dugo']) {
      expect(detectRedFlags(text).map((h) => h.key).toList(), ['blood_vomit'], reason: text);
    }
  });

  test('lead sentence does not repeat itself', () {
    final text = 'I vomited blood';
    expect(warningLead(detectRedFlags(text), text), 'You said you vomited blood.');
  });

  test('plain vomiting still counts on its own and next to other signs', () {
    final text = 'it hurts to swallow and I vomited twice today';
    final hits = detectRedFlags(text);
    expect(hits.map((h) => h.key).toList(), ['swallow', 'vomit']);
    expect(warningLead(hits, text), 'You said it hurts to swallow and you vomited twice today.');
  });
}
