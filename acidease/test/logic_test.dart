import 'package:acidease/data/models.dart';
import 'sample_data.dart';
import 'package:acidease/logic/patterns.dart';
import 'package:acidease/logic/reading.dart';
import 'package:acidease/logic/red_flags.dart';
import 'package:acidease/logic/report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Saturday 5 Dec 2026, 8 PM — the day the prototype was built.
  final now = DateTime(2026, 12, 5, 20, 0);
  final sample = buildSampleEntries(now);

  group('reading', () {
    test('sample: today is Mild with one heartburn at 3:40 PM', () {
      expect(todayLevel(sample, now), 1);
      expect(levelName(todayLevel(sample, now)), 'Mild');
      final s = todaySymptoms(sample, now);
      expect(s, hasLength(1));
      expect(s.single.label, 'Heartburn');
      expect(s.single.at, DateTime(2026, 12, 5, 15, 40));
    });

    test('empty log is Calm', () {
      expect(todayLevel(const [], now), 0);
      expect(todaySymptoms(const [], now), isEmpty);
    });

    test('symptom at 00:10 counts for its own day, not the day before', () {
      final e = [Entry(kind: EntryKind.symptom, at: DateTime(2026, 12, 5, 0, 10), label: 'Heartburn', level: 3)];
      expect(todayLevel(e, DateTime(2026, 12, 5, 9)), 3);
      expect(todayLevel(e, DateTime(2026, 12, 4, 23)), 0);
    });
  });

  group('patterns', () {
    test('sample: 13 of 28 days had heartburn', () {
      expect(heartburnDays(sample, now), 13);
    });

    test('sample: triggers match Figure 9 numbers and order', () {
      final t = triggers(sample, now);
      expect(t.take(4).map((x) => x.title).toList(), [
        'Dinner after 9 PM',
        'Fried or fatty meal',
        'Coffee, empty stomach',
        'Under 6 hours of sleep',
      ]);
      expect([t[0].followed, t[0].total], [6, 8]);
      expect([t[1].followed, t[1].total], [6, 11]);
      expect([t[2].followed, t[2].total], [2, 5]);
      expect([t[3].followed, t[3].total], [2, 6]);
    });

    test('calendar has 28 cells, today is Mild, future is empty', () {
      final c = calendarLevels(sample, now);
      expect(c, hasLength(28));
      expect(c[26], 1); // Saturday of the 4th week
      expect(c[27], -1); // Sunday, tomorrow
      expect(c.where((l) => l >= 0).length, 13);
    });

    test('empty log gives no triggers, empty calendar, zero days', () {
      expect(triggers(const [], now), isEmpty);
      expect(calendarLevels(const [], now).every((l) => l == -1), isTrue);
      expect(heartburnDays(const [], now), 0);
    });

    test('late dinner uses local hour 21:00 or later', () {
      final e = [
        Entry(
          kind: EntryKind.meal,
          at: DateTime(2026, 12, 3, 20, 59),
          label: 'Rice',
          extra: {
            'foods': ['Rice'],
          },
        ),
        Entry(
          kind: EntryKind.meal,
          at: DateTime(2026, 12, 4, 21, 0),
          label: 'Rice',
          extra: {
            'foods': ['Rice'],
          },
        ),
        Entry(kind: EntryKind.symptom, at: DateTime(2026, 12, 4, 23, 0), label: 'Heartburn', level: 2),
      ];
      final late = triggers(e, now).firstWhere((t) => t.key == 'late_dinner');
      expect([late.followed, late.total], [1, 1]);
    });
  });

  group('red flags', () {
    test('mockup sentence hits swallowing and vomiting', () {
      final keys = detectRedFlags('it hurts to swallow and I vomited twice today').map((h) => h.key).toSet();
      expect(keys, {'swallow', 'vomit'});
    });

    test('Filipino and Taglish phrases are detected', () {
      expect(detectRedFlags('hirap lumunok ako').map((h) => h.key), contains('swallow'));
      expect(detectRedFlags('may itim na dumi ako kahapon').map((h) => h.key), contains('stool'));
      expect(detectRedFlags('sobrang sakit ng dibdib ko').map((h) => h.key), contains('chest'));
      expect(detectRedFlags('nagsuka ng dugo').map((h) => h.key), contains('blood_vomit'));
    });

    test('negated mentions do not trigger', () {
      expect(detectRedFlags('no trouble swallowing, no vomiting'), isEmpty);
      expect(detectRedFlags('Throat only. No to the rest. Mostly after late dinners.'), isEmpty);
      expect(detectRedFlags('walang suka, hindi masakit lumunok'), isEmpty);
    });

    test('ordinary reflux talk is safe', () {
      expect(
        detectRedFlags('For a week I wake up with a sour taste, and my throat feels tight when I lie down.'),
        isEmpty,
      );
    });

    test('reasons use the mockup copy', () {
      final hits = detectRedFlags('it hurts to swallow and I vomited twice today');
      expect(hits.firstWhere((h) => h.key == 'swallow').reason, 'Painful swallowing needs a check-up.');
      expect(
        hits.firstWhere((h) => h.key == 'vomit').reason,
        'Repeated vomiting should not be ignored. Changing habits is not enough here.',
      );
    });
  });

  test('windows count whole calendar days, so the morning matches the evening', () {
    final morning = DateTime(2026, 12, 5, 6, 30);
    final list = buildSampleEntries(morning); // includes today's 3:40 PM heartburn
    expect(heartburnDays(list, morning), 13);
    expect(calendarLevels(list, morning)[calendarLevels(list, morning).length - 2], 1); // today (Saturday) is Mild
    expect(buildReport(list, const Settings(), morning).heartburnDays, 13);
  });
}
