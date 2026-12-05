import 'package:acidease/data/models.dart';
import 'sample_data.dart';
import 'package:acidease/logic/insights.dart';
import 'package:acidease/logic/lito.dart';
import 'package:acidease/logic/patterns.dart';
import 'package:acidease/logic/red_flags.dart';
import 'package:acidease/logic/report.dart';
import 'package:flutter_test/flutter_test.dart';

Entry meal(DateTime at, List<String> foods, {int portion = 1}) =>
    Entry(kind: EntryKind.meal, at: at, label: foods.join(', '), extra: {'foods': foods, 'portion': portion});
Entry symptom(DateTime at, int level) => Entry(kind: EntryKind.symptom, at: at, label: 'Heartburn', level: level);

void main() {
  final now = DateTime(2026, 12, 5, 20, 0);

  group('loggingStreak', () {
    test('counts consecutive days with anything logged, ending today', () {
      final e = [
        for (var d = 0; d < 4; d++) meal(DateTime(2026, 12, 5 - d, 8), ['Rice']),
      ];
      expect(loggingStreak(e, now), 4);
    });
    test('still counts up to yesterday when nothing is logged yet today', () {
      final e = [
        meal(DateTime(2026, 12, 4, 8), ['Rice']),
        meal(DateTime(2026, 12, 3, 8), ['Rice']),
      ];
      expect(loggingStreak(e, now), 2);
    });
    test('a gap breaks the streak; empty log is 0', () {
      final e = [
        meal(DateTime(2026, 12, 5, 8), ['Rice']),
        meal(DateTime(2026, 12, 3, 8), ['Rice']),
      ];
      expect(loggingStreak(e, now), 1);
      expect(loggingStreak(const [], now), 0);
    });
  });

  test('followedFlags marks which habit times had a symptom within 24 h', () {
    final e = [symptom(DateTime(2026, 12, 2, 23), 2)];
    expect(followedFlags(e, [DateTime(2026, 12, 2, 21, 30), DateTime(2026, 12, 4, 21, 30)]), [true, false]);
  });

  test('entriesOn returns that day\'s entries, oldest first', () {
    final e = [
      meal(DateTime(2026, 12, 4, 12), ['Rice']),
      meal(DateTime(2026, 12, 4, 7), ['Coffee']),
      meal(now, ['X']),
    ];
    expect(entriesOn(e, DateTime(2026, 12, 4)).map((x) => x.label), ['Coffee', 'Rice']);
  });

  group('experiment', () {
    final start = DateTime(2026, 12, 2);
    test('day states: kept, broke, today, future', () {
      final e = [
        meal(DateTime(2026, 12, 2, 19), ['Rice']), // kept
        meal(DateTime(2026, 12, 3, 21, 30), ['Rice']), // late dinner: broke
        meal(DateTime(2026, 12, 4, 18), ['Rice']), // kept
      ];
      final s = experimentDays('late_dinner', start, e, now);
      expect(s, [
        DayState.kept,
        DayState.broke,
        DayState.kept,
        DayState.today,
        DayState.future,
        DayState.future,
        DayState.future,
      ]);
      expect(experimentDayNumber(start, now), 4);
    });
    test('each habit has its own rule', () {
      final fried = [
        meal(DateTime(2026, 12, 2, 12), ['Fried chicken']),
      ];
      expect(experimentDays('fried', start, fried, now).first, DayState.broke);
      final coffee = [
        meal(DateTime(2026, 12, 2, 7), ['Coffee']),
        meal(DateTime(2026, 12, 2, 12), ['Rice']),
      ];
      expect(experimentDays('coffee_empty', start, coffee, now).first, DayState.broke);
      final big = [
        meal(DateTime(2026, 12, 2, 12), ['Rice'], portion: 2),
      ];
      expect(experimentDays('large_portion', start, big, now).first, DayState.broke);
    });
    test('Settings round-trips the experiment and can clear it', () {
      final s = const Settings().copyWith(experimentKey: 'late_dinner', experimentStart: start);
      final back = Settings.fromJson(s.toJson());
      expect(back.experimentKey, 'late_dinner');
      expect(back.experimentStart, start);
      expect(back.copyWith(clearExperiment: true).experimentKey, isNull);
    });
    test('experimentTitle names the change to try', () {
      expect(experimentTitle('late_dinner'), 'Dinner before 9 PM');
      expect(experimentTitle('fried'), 'No fried food');
    });
  });

  test('reportDays lists the days behind each report number (sample data)', () {
    final list = buildSampleEntries(now);
    final r = reportDays(list, now);
    expect(r.heartburn.length, 13);
    expect(r.nights.length, 8);
    expect(r.antacid.length, 9);
    expect(r.heartburn.first.$1.isAfter(r.heartburn.last.$1), isTrue); // newest first
    expect(r.heartburn.every((d) => d.$2 >= 1), isTrue);
    expect(r.heartburn.length, heartburnDays(list, now, days: 30));
  });

  test('quickReplies fit the conversation stage', () {
    expect(quickReplies(const LitoState()), contains('Give me tips'));
    final screening = quickReplies(const LitoState(stage: LitoStage.awaitingScreening, symptom: 'throat tightness'));
    expect(screening.first, startsWith('Throat only'));
    expect(screening.length, greaterThanOrEqualTo(2));
  });

  test('patternMood maps heartburn days to a Lito face', () {
    expect([0, 3, 13, 15, 22].map(patternMood).toList(), [0, 1, 2, 3, 4]);
  });

  test('every report warning sign has a warning-screen reason', () {
    for (final k in reportFlagLabels.keys) {
      expect(redFlagFor(k).key, k);
      expect(redFlagFor(k).reason, isNotEmpty);
    }
  });
}
