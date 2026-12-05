import '../data/models.dart';

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

const levelNames = ['Calm', 'Mild', 'Medium', 'Strong', 'Severe'];
String levelName(int level) => levelNames[level.clamp(0, 4)];

/// Symptoms logged today (level ≥ 1), oldest first.
List<Entry> todaySymptoms(List<Entry> entries, DateTime now) =>
    entries.where((e) => e.kind == EntryKind.symptom && e.level >= 1 && sameDay(e.at, now)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));

/// Today's reading: the highest symptom level logged today, Calm (0) if none.
int todayLevel(List<Entry> entries, DateTime now) =>
    todaySymptoms(entries, now).fold(0, (m, e) => e.level > m ? e.level : m);
