import 'dart:convert';

enum EntryKind { meal, symptom, sleep, stress }

/// One logged item. See readme/ARCHITECTURE.md for the meaning of [extra] per kind.
///
/// meal:    label = foods joined by ", ";  extra {mealType, portion (0 small,1 regular,2 large), foods: [..]}
/// symptom: label = symptom name; level 0–4;  extra {antacid: bool, ownWords: String?}
/// sleep:   extra {hours: double, layDownAfterEating: bool}
/// stress:  level 0–4
class Entry {
  final int? id;
  final EntryKind kind;
  final DateTime at;
  final String label;
  final int level;
  final Map<String, dynamic> extra;

  Entry({
    this.id,
    required this.kind,
    required this.at,
    required this.label,
    this.level = 0,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? const {};

  List<String> get foods => (extra['foods'] as List?)?.cast<String>() ?? const [];
  String? get mealType => extra['mealType'] as String?;
  int get portion => (extra['portion'] as num?)?.toInt() ?? 1;
  double get hours => (extra['hours'] as num?)?.toDouble() ?? 0;
  bool get antacid => extra['antacid'] == true;
  String? get ownWords => extra['ownWords'] as String?;

  Map<String, Object?> toRow() => {
    'id': id,
    'kind': kind.name,
    'at': at.millisecondsSinceEpoch,
    'label': label,
    'level': level,
    'extra': jsonEncode(extra),
  };

  static Entry fromRow(Map<String, Object?> r) => Entry(
    id: r['id'] as int,
    kind: EntryKind.values.byName(r['kind'] as String),
    at: DateTime.fromMillisecondsSinceEpoch(r['at'] as int),
    label: r['label'] as String,
    level: r['level'] as int,
    extra: (jsonDecode(r['extra'] as String) as Map).cast<String, dynamic>(),
  );
}

class ChatMsg {
  final int? id;
  final bool fromUser;
  final String text;

  /// Lito advice card (see LitoCard.toJson) when present.
  final Map<String, dynamic>? card;
  final DateTime at;

  ChatMsg({this.id, required this.fromUser, required this.text, this.card, required this.at});

  Map<String, Object?> toRow() => {
    'id': id,
    'fromUser': fromUser ? 1 : 0,
    'text': text,
    'card': card == null ? null : jsonEncode(card),
    'at': at.millisecondsSinceEpoch,
  };

  static ChatMsg fromRow(Map<String, Object?> r) => ChatMsg(
    id: r['id'] as int,
    fromUser: r['fromUser'] == 1,
    text: r['text'] as String,
    card: r['card'] == null ? null : (jsonDecode(r['card'] as String) as Map).cast<String, dynamic>(),
    at: DateTime.fromMillisecondsSinceEpoch(r['at'] as int),
  );
}

class Settings {
  final String name;

  /// Minutes after midnight; default 23:00. Dinner target = bedtime − 150 min.
  final int bedtimeMinutes;
  final bool reminderOn;
  final bool onboarded;
  final List<String> customFoods;
  final List<String> customSymptoms;

  /// Warning-sign screening answers: key → true (yes) / false (no).
  final Map<String, bool> flagAnswers;

  /// "Try it for a week" experiment on Patterns: trigger key and start day, null when none.
  final String? experimentKey;
  final DateTime? experimentStart;

  const Settings({
    this.name = '',
    this.bedtimeMinutes = 23 * 60,
    this.reminderOn = true,
    this.onboarded = false,
    this.customFoods = const [],
    this.customSymptoms = const [],
    this.flagAnswers = const {},
    this.experimentKey,
    this.experimentStart,
  });

  int get dinnerMinutes => (bedtimeMinutes - 150) % (24 * 60);

  Settings copyWith({
    String? name,
    int? bedtimeMinutes,
    bool? reminderOn,
    bool? onboarded,
    List<String>? customFoods,
    List<String>? customSymptoms,
    Map<String, bool>? flagAnswers,
    String? experimentKey,
    DateTime? experimentStart,
    bool clearExperiment = false,
  }) => Settings(
    name: name ?? this.name,
    bedtimeMinutes: bedtimeMinutes ?? this.bedtimeMinutes,
    reminderOn: reminderOn ?? this.reminderOn,
    onboarded: onboarded ?? this.onboarded,
    customFoods: customFoods ?? this.customFoods,
    customSymptoms: customSymptoms ?? this.customSymptoms,
    flagAnswers: flagAnswers ?? this.flagAnswers,
    experimentKey: clearExperiment ? null : experimentKey ?? this.experimentKey,
    experimentStart: clearExperiment ? null : experimentStart ?? this.experimentStart,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'bedtimeMinutes': bedtimeMinutes,
    'reminderOn': reminderOn,
    'onboarded': onboarded,
    'customFoods': customFoods,
    'customSymptoms': customSymptoms,
    'flagAnswers': flagAnswers,
    'experimentKey': experimentKey,
    'experimentStart': experimentStart?.millisecondsSinceEpoch,
  };

  static Settings fromJson(Map<String, dynamic> j) => Settings(
    name: j['name'] as String? ?? '',
    bedtimeMinutes: j['bedtimeMinutes'] as int? ?? 23 * 60,
    reminderOn: j['reminderOn'] as bool? ?? true,
    onboarded: j['onboarded'] as bool? ?? false,
    customFoods: (j['customFoods'] as List?)?.cast<String>() ?? const [],
    customSymptoms: (j['customSymptoms'] as List?)?.cast<String>() ?? const [],
    flagAnswers: (j['flagAnswers'] as Map?)?.cast<String, bool>() ?? const {},
    experimentKey: j['experimentKey'] as String?,
    experimentStart: j['experimentStart'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(j['experimentStart'] as int),
  );
}
