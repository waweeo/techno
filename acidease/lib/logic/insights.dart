import '../data/models.dart';
import 'lito.dart';
import 'patterns.dart';
import 'reading.dart';

/// Small pure helpers behind the interactive screens (streak, calendar day sheet,
/// "try it for a week" experiment, report drill-downs, Ask quick replies).

/// Days in a row with anything logged, ending today (or yesterday if nothing is logged yet today).
int loggingStreak(List<Entry> entries, DateTime now) {
  final days = entries.map((e) => dayOf(e.at)).toSet();
  var d = dayOf(now);
  if (!days.contains(d)) d = DateTime(d.year, d.month, d.day - 1);
  var n = 0;
  while (days.contains(d)) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

/// For each habit time, whether a symptom (level ≥ 1) came within the next 24 hours.
List<bool> followedFlags(List<Entry> entries, List<DateTime> times) {
  final s = entries.where((e) => e.kind == EntryKind.symptom && e.level >= 1).map((e) => e.at).toList();
  return [for (final t in times) s.any((x) => x.isAfter(t) && !x.isAfter(t.add(const Duration(hours: 24))))];
}

/// Everything logged on [day], oldest first.
List<Entry> entriesOn(List<Entry> entries, DateTime day) =>
    entries.where((e) => sameDay(e.at, day)).toList()..sort((a, b) => a.at.compareTo(b.at));

// ---------------------------------------------------------------- experiment

enum DayState { kept, broke, noLog, today, future }

const _experimentTitles = {
  'late_dinner': 'Dinner before 9 PM',
  'fried': 'No fried food',
  'coffee_empty': 'Eat before coffee',
  'short_sleep': 'Sleep 6+ hours',
  'softdrink': 'No softdrinks',
  'large_portion': 'Smaller portions',
  'stress': 'A calm break each day',
};

String experimentTitle(String key) => _experimentTitles[key] ?? 'Try a change';

const _fried = ['fried', 'lechon', 'chicharon', 'crispy', 'fries', 'sisig'];
const _soft = ['softdrink', 'soft drink', 'soda', 'cola', 'coke'];
bool _has(Entry e, List<String> w) => e.foods.any((f) => w.any((x) => f.toLowerCase().contains(x)));
bool _coffee(String f) => f.toLowerCase().contains('coffee') || f.toLowerCase().contains('kape');

/// Whether the habit [key] happened on a day with these [entries] (oldest first).
bool _broke(String key, List<Entry> day) {
  final meals = day.where((e) => e.kind == EntryKind.meal).toList();
  return switch (key) {
    'late_dinner' => meals.any((m) => m.at.hour >= 21),
    'fried' => meals.any((m) => _has(m, _fried)),
    'coffee_empty' => meals.isNotEmpty && meals.first.foods.isNotEmpty && meals.first.foods.every(_coffee),
    'short_sleep' => day.any((e) => e.kind == EntryKind.sleep && e.hours > 0 && e.hours < 6),
    'softdrink' => meals.any((m) => _has(m, _soft)),
    'large_portion' => meals.any((m) => m.portion == 2),
    'stress' => day.any((e) => e.kind == EntryKind.stress && e.level >= 3),
    _ => false,
  };
}

/// Day N (1-based) of an experiment that started on [start]. Over 7 means it has finished.
int experimentDayNumber(DateTime start, DateTime now) =>
    DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays + 1;

/// The 7 days of an experiment: kept, broke, nothing logged, today (unless already broken), or still ahead.
List<DayState> experimentDays(String key, DateTime start, List<Entry> entries, DateTime now) {
  final today = dayOf(now);
  return [
    for (var i = 0; i < 7; i++)
      () {
        final d = DateTime(start.year, start.month, start.day + i);
        if (d.isAfter(today)) return DayState.future;
        final day = entriesOn(entries, d);
        if (_broke(key, day)) return DayState.broke;
        if (d == today) return DayState.today;
        return day.isEmpty ? DayState.noLog : DayState.kept;
      }(),
  ];
}

// ---------------------------------------------------------------- report drill-down

class ReportDays {
  /// (day, worst level) — newest first.
  final List<(DateTime, int)> heartburn;

  /// (evening date, worst level that night) — newest first.
  final List<(DateTime, int)> nights;

  /// (day, worst level) for days an antacid was taken — newest first.
  final List<(DateTime, int)> antacid;
  const ReportDays(this.heartburn, this.nights, this.antacid);
}

/// The days behind the Report's three numbers (same 30-day window as buildReport).
ReportDays reportDays(List<Entry> entries, DateTime now) {
  final start = windowStart(now, 30);
  final recent = entries.where(
    (e) => e.kind == EntryKind.symptom && e.level >= 1 && !e.at.isBefore(start) && e.at.isBefore(dayEnd(now)),
  );
  List<(DateTime, int)> worst(Map<DateTime, int> m) =>
      [for (final e in m.entries) (e.key, e.value)]..sort((a, b) => b.$1.compareTo(a.$1));
  void put(Map<DateTime, int> m, DateTime d, int l) => m[d] = (m[d] ?? 0) > l ? m[d]! : l;

  final hb = <DateTime, int>{}, ant = <DateTime, int>{};
  for (final e in recent) {
    put(hb, dayOf(e.at), e.level);
    if (e.antacid) put(ant, dayOf(e.at), e.level);
  }
  final nightLevel = <DateTime, int>{};
  for (final e in recent) {
    if (e.at.hour >= 21) put(nightLevel, dayOf(e.at), e.level);
    if (e.at.hour < 6) put(nightLevel, dayOf(e.at).subtract(const Duration(days: 1)), e.level);
  }
  final nights = badNights(entries, now, days: 30).toSet();
  nightLevel.removeWhere((k, _) => !nights.contains(k));
  return ReportDays(worst(hb), worst(nightLevel), worst(ant));
}

// ---------------------------------------------------------------- Ask + Patterns

/// Tappable suggestions under the chat, fitted to where the conversation is.
List<String> quickReplies(LitoState s) => s.stage == LitoStage.awaitingScreening
    ? const ['Throat only. No to the rest.', 'Chest only. No to the rest.', 'Yes, one of those.']
    : const ['I have heartburn', 'Sour taste at night', 'Give me tips'];

/// Lito's face on Patterns, from heartburn days in the last 4 weeks.
int patternMood(int days) => switch (days) {
  0 => 0,
  <= 5 => 1,
  <= 13 => 2,
  <= 20 => 3,
  _ => 4,
};
