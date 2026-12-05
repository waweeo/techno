import '../data/models.dart';
import 'reading.dart';

/// "What came before symptoms": how often a habit was followed by a symptom within 24 hours.
class Trigger {
  final String key;
  final String title;
  final int followed;
  final int total;

  /// When each occurrence happened, oldest first (used for "See the N nights").
  final List<DateTime> times;
  const Trigger(this.key, this.title, this.followed, this.total, this.times);
  double get ratio => total == 0 ? 0 : followed / total;
}

const _fried = ['fried', 'lechon', 'chicharon', 'crispy', 'fries', 'sisig'];
const _soft = ['softdrink', 'soft drink', 'soda', 'cola', 'coke'];
bool _isCoffee(String f) => f.toLowerCase().contains('coffee') || f.toLowerCase().contains('kape');
bool _any(Entry e, List<String> words) => e.foods.any((f) => words.any((w) => f.toLowerCase().contains(w)));

bool _isSymptom(Entry e) => e.kind == EntryKind.symptom && e.level >= 1;

/// Start of the window: midnight [days]−1 days before today.
/// Windows count whole calendar days: everything logged today counts, even if timed later than now.
DateTime dayEnd(DateTime now) => DateTime(now.year, now.month, now.day + 1);

DateTime windowStart(DateTime now, int days) => DateTime(now.year, now.month, now.day - (days - 1));

List<Trigger> triggers(List<Entry> entries, DateTime now, {int days = 28}) {
  final start = windowStart(now, days);
  final inWin = entries.where((e) => !e.at.isBefore(start) && e.at.isBefore(dayEnd(now))).toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  final symptoms = entries.where(_isSymptom).map((e) => e.at).toList();
  bool followed(DateTime t) => symptoms.any((s) => s.isAfter(t) && !s.isAfter(t.add(const Duration(hours: 24))));

  final meals = inWin.where((e) => e.kind == EntryKind.meal).toList();
  final firstMealOfDay = <DateTime, Entry>{};
  for (final m in meals) {
    firstMealOfDay.putIfAbsent(dayOf(m.at), () => m);
  }

  final defs = <String, (String, Iterable<Entry>)>{
    'late_dinner': ('Dinner after 9 PM', meals.where((m) => m.at.hour >= 21)),
    'fried': ('Fried or fatty meal', meals.where((m) => _any(m, _fried))),
    'coffee_empty': (
      'Coffee, empty stomach',
      firstMealOfDay.values.where((m) => m.foods.isNotEmpty && m.foods.every(_isCoffee)),
    ),
    'short_sleep': (
      'Under 6 hours of sleep',
      inWin.where((e) => e.kind == EntryKind.sleep && e.hours > 0 && e.hours < 6),
    ),
    'softdrink': ('Softdrinks', meals.where((m) => _any(m, _soft))),
    'large_portion': ('Large portion', meals.where((m) => m.portion == 2)),
    'stress': ('High stress day', inWin.where((e) => e.kind == EntryKind.stress && e.level >= 3)),
  };

  final out = <Trigger>[];
  defs.forEach((key, def) {
    final events = def.$2.toList();
    if (events.isEmpty) return;
    out.add(
      Trigger(key, def.$1, events.where((e) => followed(e.at)).length, events.length, events.map((e) => e.at).toList()),
    );
  });
  out.sort((a, b) {
    final r = b.ratio.compareTo(a.ratio);
    return r != 0 ? r : b.total.compareTo(a.total);
  });
  return out;
}

/// Days in the last [days] days (including today) with at least one symptom.
int heartburnDays(List<Entry> entries, DateTime now, {int days = 28}) {
  final start = windowStart(now, days);
  return entries
      .where((e) => _isSymptom(e) && !e.at.isBefore(start) && e.at.isBefore(dayEnd(now)))
      .map((e) => dayOf(e.at))
      .toSet()
      .length;
}

/// First day shown in the calendar: Monday three weeks before this week's Monday.
DateTime calendarStart(DateTime now) => DateTime(now.year, now.month, now.day - (now.weekday - 1) - 21);

/// 28 cells (4 Monday-first weeks ending this week). Each cell is the worst symptom level that day, −1 if none or future.
List<int> calendarLevels(List<Entry> entries, DateTime now) {
  final start = calendarStart(now);
  final cells = List<int>.filled(28, -1);
  for (final e in entries.where(_isSymptom)) {
    final d = dayOf(e.at);
    final i = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    if (i < 0 || i > 27 || !e.at.isBefore(dayEnd(now))) continue;
    if (e.level > cells[i]) cells[i] = e.level;
  }
  return cells;
}

/// Nights (21:00–05:59) with a symptom, newest first, keyed by the evening's date.
List<DateTime> badNights(List<Entry> entries, DateTime now, {int days = 30}) {
  final start = windowStart(now, days);
  final nights = <DateTime>{};
  for (final e in entries.where(_isSymptom)) {
    if (e.at.isBefore(start) || !e.at.isBefore(dayEnd(now))) continue;
    if (e.at.hour >= 21) nights.add(dayOf(e.at));
    if (e.at.hour < 6) nights.add(dayOf(e.at).subtract(const Duration(days: 1)));
  }
  return nights.toList()..sort((a, b) => b.compareTo(a));
}
