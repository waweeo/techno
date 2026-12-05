import 'package:acidease/data/models.dart';

/// Test fixture (no longer shipped in the app): a demo log that reproduces the numbers in the Chapter 2 mockups (Figures 7–10):
/// 13 of 28 days with heartburn, dinner after 9 PM 6 of 8, fried 6 of 11, coffee on an empty stomach 2 of 5,
/// under 6 h sleep 2 of 6, 8 nights with symptoms, 9 antacid days, today Mild heartburn at 3:40 PM.
///
/// Day index k runs 0..26; index 26 is today. When today is a Saturday the calendar matches Figure 9.
List<Entry> buildSampleEntries(DateTime now) {
  DateTime at(int k, int h, int m) => DateTime(now.year, now.month, now.day - (26 - k), h, m);

  const symptomLevels = {1: 1, 3: 2, 4: 1, 7: 2, 9: 4, 10: 1, 15: 2, 17: 4, 18: 1, 21: 1, 23: 2, 25: 4, 26: 1};
  const nightSymptoms = {1, 3, 7, 9, 15, 17, 21, 23};
  const antacidDays = {3, 4, 7, 9, 15, 17, 18, 23, 25};
  const friedLunch = {0, 2, 4, 5, 10, 12, 13, 18, 21, 23, 25};
  const lateDinner = {3, 7, 9, 11, 15, 17, 19, 21};
  const coffeeOnly = {6, 10, 13, 20, 25};
  const shortSleep = {4, 6, 12, 14, 18, 20};
  const lunches = [
    ['Adobo', 'Rice'],
    ['Sinigang', 'Rice'],
    ['Tinola', 'Rice'],
  ];
  const dinners = [
    ['Pinakbet', 'Rice'],
    ['Sinigang', 'Rice'],
    ['Pancit'],
    ['Tinola', 'Rice'],
  ];

  Entry meal(DateTime t, String type, List<String> foods) => Entry(
    kind: EntryKind.meal,
    at: t,
    label: foods.join(', '),
    extra: {'mealType': type, 'portion': 1, 'foods': foods},
  );

  final out = <Entry>[];
  for (var k = 0; k <= 26; k++) {
    final today = k == 26;
    if (!today) {
      out.add(
        Entry(
          kind: EntryKind.sleep,
          at: at(k, 7, 0),
          label: 'Sleep',
          extra: {'hours': shortSleep.contains(k) ? 5.0 : 7.5, 'layDownAfterEating': lateDinner.contains(k - 1)},
        ),
      );
    }
    out.add(
      coffeeOnly.contains(k)
          ? meal(at(k, 7, 0), 'Breakfast', ['Coffee'])
          : meal(at(k, 7, 10), 'Breakfast', ['Pandesal', 'Coffee']),
    );
    out.add(
      friedLunch.contains(k)
          ? meal(at(k, 12, 30), 'Lunch', ['Fried chicken', 'Rice'])
          : meal(at(k, 12, 30), 'Lunch', today ? ['Adobo', 'Rice'] : lunches[k % lunches.length]),
    );
    if (!today) {
      out.add(meal(lateDinner.contains(k) ? at(k, 21, 30) : at(k, 19, 0), 'Dinner', dinners[k % dinners.length]));
    }
    final level = symptomLevels[k];
    if (level != null) {
      final t = today ? at(k, 15, 40) : (nightSymptoms.contains(k) ? at(k, 23, 30) : at(k, 15, 0));
      out.add(
        Entry(
          kind: EntryKind.symptom,
          at: t,
          label: 'Heartburn',
          level: level,
          extra: {'antacid': antacidDays.contains(k)},
        ),
      );
    }
    if (k == 23) {
      out.add(
        Entry(
          kind: EntryKind.symptom,
          at: at(k, 23, 35),
          label: 'Throat tightness',
          level: 1,
          extra: {'antacid': false, 'ownWords': 'Throat tightness when lying down'},
        ),
      );
    }
  }
  return out;
}

/// The mockup conversation (Figure 8). Replayed through Lito when sample data is loaded.
const sampleConversation = [
  'For a week I wake up with a sour taste, and my throat feels tight when I lie down.',
  'Throat only. No to the rest. Mostly after late dinners.',
];

/// Screening answers shown on the report (Figure 10): all "No".
const sampleFlagAnswers = {'swallow': false, 'vomit': false, 'stool': false, 'weight': false};
