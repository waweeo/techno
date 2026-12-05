import 'package:acidease/data/models.dart';
import 'sample_data.dart';
import 'package:acidease/logic/lito.dart';
import 'package:acidease/logic/report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 5, 20, 0);
  final sample = buildSampleEntries(now);

  group('Lito', () {
    test('mockup conversation: screening question, then the advice card', () {
      final r1 = litoRespond(sampleConversation[0], const LitoState(), sample, now);
      expect(r1.flags, isEmpty);
      expect(
        r1.text,
        'Is the tightness in your throat or your chest? Any trouble swallowing, vomiting, black stools or weight loss?',
      );
      expect(r1.next.stage, LitoStage.awaitingScreening);
      expect(r1.next.symptom, 'throat tightness');

      final r2 = litoRespond(sampleConversation[1], r1.next, sample, now);
      expect(r2.flags, isEmpty);
      final c = r2.card!;
      expect(c.lead, 'That matches your log.');
      expect(c.dotsTitle, 'Bad nights followed by a dinner after 9 PM');
      expect([c.dotsOn, c.dotsTotal], [4, 5]);
      expect(c.dots, [true, true, true, true, false]);
      expect(c.dotsCaption, '4 of your last 5 bad nights');
      expect(c.tip, 'Finish dinner 2 to 3 hours before bed and raise the head of your bed.');
      expect(c.source, "From your log and the 2022 ACG guideline. I can't diagnose, so see a doctor if it continues.");
      expect(c.link1, 'Track throat tightness');
      expect(c.link2, 'See the 4 nights');
      expect(r2.next.stage, LitoStage.idle);
      expect(r2.flagAnswers, {'swallow': false, 'vomit': false, 'stool': false, 'weight': false});
      expect(r2.summary, 'Throat tightness when lying down');
    });

    test('red flags win over everything', () {
      final r = litoRespond('I vomited blood this morning', const LitoState(), sample, now);
      expect(r.flags.map((f) => f.key), contains('blood_vomit'));
      expect(r.text, isNull);
      expect(r.card, isNull);
    });

    test('red flag in the screening answer is caught', () {
      final r1 = litoRespond('my heartburn is bad', const LitoState(), sample, now);
      final r2 = litoRespond('yes, it hurts to swallow', r1.next, sample, now);
      expect(r2.flags.map((f) => f.key), contains('swallow'));
    });

    test('unknown message gets a clarifying question, never a guess', () {
      final r = litoRespond('kumusta', const LitoState(), sample, now);
      expect(r.text, contains('Tell me'));
      expect(r.card, isNull);
    });

    test('with an empty log Lito asks the user to keep logging', () {
      final r1 = litoRespond('I have heartburn after meals', const LitoState(), const [], now);
      final r2 = litoRespond('no', r1.next, const [], now);
      expect(r2.card, isNull);
      expect(r2.text, contains('Keep logging'));
    });

    test('Filipino symptom words are understood', () {
      final r = litoRespond('mahapdi ang sikmura ko', const LitoState(), sample, now);
      expect(r.next.stage, LitoStage.awaitingScreening);
      expect(r.next.symptom, 'heartburn');
    });

    test('card round-trips through JSON', () {
      final r1 = litoRespond(sampleConversation[0], const LitoState(), sample, now);
      final c = litoRespond(sampleConversation[1], r1.next, sample, now).card!;
      final back = LitoCard.fromJson(c.toJson());
      expect(back.dots, c.dots);
      expect(back.link2, c.link2);
    });
  });

  group('report', () {
    test('sample numbers match Figure 10', () {
      final r = buildReport(sample, const Settings(flagAnswers: sampleFlagAnswers), now);
      expect([r.heartburnDays, r.symptomNights, r.antacidDays], [13, 8, 9]);
      expect(r.strongest!.title, 'Dinner after 9 PM');
      expect([r.strongest!.followed, r.strongest!.total], [6, 8]);
      expect(r.ownWords, 'Throat tightness when lying down');
      expect(r.flags, {'swallow': false, 'vomit': false, 'stool': false, 'weight': false});
    });

    test('empty log gives zeros and a PDF still renders', () async {
      final r = buildReport(const [], const Settings(), now);
      expect([r.heartburnDays, r.symptomNights, r.antacidDays], [0, 0, 0]);
      expect(r.strongest, isNull);
      expect(r.flags.values.every((v) => v == null), isTrue);
      final bytes = await reportPdf(r, 'Ana');
      expect(bytes.length, greaterThan(500));
    });
  });
}
