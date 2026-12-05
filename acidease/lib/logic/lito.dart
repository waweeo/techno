import '../data/models.dart';
import 'patterns.dart';
import 'red_flags.dart';

/// Scripted Lito (pilot version). Pure function: message + state + log → reply.
/// Order: red flags first, then the conversation script. Lito never names a condition or a medicine.

enum LitoStage { idle, awaitingScreening }

class LitoState {
  final LitoStage stage;

  /// Symptom being discussed, lower case, e.g. "throat tightness".
  final String? symptom;

  /// The user's own description, e.g. "Throat tightness when lying down".
  final String? summary;
  const LitoState({this.stage = LitoStage.idle, this.symptom, this.summary});
}

class LitoCard {
  final String lead, dotsTitle, dotsCaption, tip, source, link1, link2, triggerKey;
  final List<bool> dots;
  const LitoCard({
    required this.lead,
    required this.dotsTitle,
    required this.dots,
    required this.dotsCaption,
    required this.tip,
    required this.source,
    required this.link1,
    required this.link2,
    required this.triggerKey,
  });
  int get dotsOn => dots.where((d) => d).length;
  int get dotsTotal => dots.length;

  Map<String, dynamic> toJson() => {
    'lead': lead,
    'dotsTitle': dotsTitle,
    'dots': dots,
    'dotsCaption': dotsCaption,
    'tip': tip,
    'source': source,
    'link1': link1,
    'link2': link2,
    'triggerKey': triggerKey,
  };

  static LitoCard fromJson(Map<String, dynamic> j) => LitoCard(
    lead: j['lead'] as String,
    dotsTitle: j['dotsTitle'] as String,
    dots: (j['dots'] as List).cast<bool>(),
    dotsCaption: j['dotsCaption'] as String,
    tip: j['tip'] as String,
    source: j['source'] as String,
    link1: j['link1'] as String,
    link2: j['link2'] as String,
    triggerKey: j['triggerKey'] as String,
  );
}

class LitoReply {
  final String? text;
  final LitoCard? card;
  final List<RedFlagHit> flags;
  final LitoState next;

  /// Screening answers to store (key → true yes / false no).
  final Map<String, bool> flagAnswers;

  /// The user's symptom in their own words, for the report.
  final String? summary;
  const LitoReply({
    this.text,
    this.card,
    this.flags = const [],
    required this.next,
    this.flagAnswers = const {},
    this.summary,
  });
}

const litoSource = "From your log and the 2022 ACG guideline. I can't diagnose, so see a doctor if it continues.";

/// Symptom name → (regex, the noun used in the screening question). Most specific first.
final _symptoms = <String, (RegExp, String)>{
  'throat tightness': (
    RegExp(
      r'throat\s+(feels\s+)?tight|tight\w*\s+(in\s+)?(my\s+)?throat|masikip\s+(ang\s+)?lalamunan|lump in (my )?throat',
    ),
    'tightness',
  ),
  'regurgitation': (RegExp(r'regurgitat\w*|comes?\s+(back\s+)?up|umaakyat|bumabalik ang kinain'), 'sour liquid'),
  'heartburn': (RegExp(r'heartburn|burning|hapdi|mahapdi|sikmura|hyperacid|acid'), 'burning'),
  'sour taste': (RegExp(r'sour\s+taste|bitter\s+taste|maasim|mapait'), 'sour taste'),
  'chest discomfort': (RegExp(r'chest\s+(feels|discomfort|tight)|dibdib'), 'discomfort'),
  'cough': (RegExp(r'cough\w*|\bubo\b|inuubo'), 'cough'),
  'bloating': (RegExp(r'bloat\w*|kabag|gas\b'), 'bloating'),
  'nausea': (RegExp(r'nause\w*|nasusuka|feel sick'), 'nausea'),
};

const _tips = {
  'late_dinner': 'Finish dinner 2 to 3 hours before bed and raise the head of your bed.',
  'fried': 'Try grilled, boiled or steamed food instead of fried for a week.',
  'coffee_empty': 'Eat something before your first coffee of the day.',
  'short_sleep': "Aim for 7 hours of sleep, and don't lie down right after eating.",
  'softdrink': 'Swap softdrinks for water this week.',
  'large_portion': 'Try smaller portions, especially at dinner.',
  'stress': 'Try a short walk or a breathing break after stressful days.',
};

const _phrases = {
  'late_dinner': 'a dinner after 9 PM',
  'fried': 'a fried or fatty meal',
  'coffee_empty': 'coffee on an empty stomach',
  'short_sleep': 'under 6 hours of sleep',
  'softdrink': 'a softdrink',
  'large_portion': 'a large portion',
  'stress': 'a high-stress day',
};

const _mentions = {
  'late_dinner': ['late dinner', 'late meal', 'late night', 'gabi', 'midnight'],
  'fried': ['fried', 'prito', 'oily', 'mamantika'],
  'coffee_empty': ['coffee', 'kape'],
  'short_sleep': ['sleep', 'tulog', 'puyat'],
  'softdrink': ['softdrink', 'soda', 'coke'],
  'large_portion': ['big meal', 'ate a lot', 'busog', 'large'],
  'stress': ['stress', 'pressure', 'anxious'],
};

String? _findSymptom(String t) {
  for (final e in _symptoms.entries) {
    if (e.value.$1.hasMatch(t)) return e.key;
  }
  return null;
}

String _summary(String symptom, String t) {
  final s = symptom[0].toUpperCase() + symptom.substring(1);
  if (RegExp(r'lie down|lying|lay down|nakahiga|humiga|higa|in bed').hasMatch(t)) return '$s when lying down';
  if (RegExp(r'after (eating|meals?|i eat)|pagkatapos kumain').hasMatch(t)) return '$s after meals';
  if (RegExp(r'morning|wake up|gising|umaga').hasMatch(t)) return '$s in the morning';
  return s;
}

bool _isYes(String t) => RegExp(r'^\s*(yes|yeah|oo|opo|meron|mayroon)\b').hasMatch(t);
bool _saysNo(String t) => RegExp(r"\b(no|none|wala|walang|hindi|nope)\b").hasMatch(t);

LitoReply litoRespond(String message, LitoState state, List<Entry> log, DateTime now) {
  final t = message.toLowerCase().trim();

  final flags = detectRedFlags(message);
  if (flags.isNotEmpty) {
    return LitoReply(flags: flags, next: const LitoState(), flagAnswers: {for (final f in flags) f.key: true});
  }

  if (state.stage == LitoStage.awaitingScreening) {
    if (_isYes(t) && !_saysNo(t)) {
      return LitoReply(
        text:
            'Which one: trouble swallowing, vomiting, black stools or weight loss? Any of these needs a doctor to check.',
        next: state,
      );
    }
    final answers = _saysNo(t)
        ? const {'swallow': false, 'vomit': false, 'stool': false, 'weight': false}
        : const <String, bool>{};
    return _advice(t, state, log, now, answers);
  }

  final symptom = _findSymptom(t);
  if (symptom != null) {
    final noun = _symptoms[symptom]!.$2;
    return LitoReply(
      text: 'Is the $noun in your throat or your chest? Any trouble swallowing, vomiting, black stools or weight loss?',
      next: LitoState(stage: LitoStage.awaitingScreening, symptom: symptom, summary: _summary(symptom, t)),
    );
  }

  if (RegExp(r'\b(tip|tips|advice|what (can|should) i|ano (ang )?dapat|paano)\b').hasMatch(t)) {
    return const LitoReply(
      text:
          'A few things help many people: finish dinner 2 to 3 hours before bed, raise the head of your bed, '
          'eat smaller meals, and notice which foods come before your symptoms. Tell me what you feel and I can look at your log.',
      next: LitoState(),
    );
  }

  return const LitoReply(
    text: 'Tell me a bit more: what do you feel, where, and when does it happen?',
    next: LitoState(),
  );
}

LitoReply _advice(String answer, LitoState state, List<Entry> log, DateTime now, Map<String, bool> answers) {
  final symptom = state.symptom ?? 'heartburn';
  final ts = triggers(log, now).where((x) => x.followed > 0).toList();
  final symptomDays = heartburnDays(log, now);
  if (ts.isEmpty || symptomDays < 3) {
    return LitoReply(
      text:
          'Thanks. For now, try finishing dinner 2 to 3 hours before bed and raising the head of your bed. '
          'Keep logging for a week so I can find your pattern. $litoSource',
      next: const LitoState(),
      flagAnswers: answers,
      summary: state.summary,
    );
  }

  // Prefer a trigger the user mentioned, if it is a real pattern in the log.
  var top = ts.first;
  for (final x in ts) {
    if ((_mentions[x.key] ?? const []).any(answer.contains) && x.ratio >= 0.3) {
      top = x;
      break;
    }
  }
  final mentioned = (_mentions[top.key] ?? const []).any(answer.contains);

  // Dots: the last 5 bad nights (oldest first); on = the habit happened in the 24 h before that night's symptom.
  final symptomTimes = log.where((e) => e.kind == EntryKind.symptom && e.level >= 1).map((e) => e.at).toList()..sort();
  final nights = badNights(log, now).take(5).toList().reversed.toList();
  final dots = <bool>[];
  for (final n in nights) {
    final s = symptomTimes.firstWhere(
      (x) =>
          (x.hour >= 21 && x.year == n.year && x.month == n.month && x.day == n.day) ||
          (x.hour < 6 && x.difference(n).inHours < 36 && x.isAfter(n)),
      orElse: () => n,
    );
    dots.add(top.times.any((h) => h.isBefore(s) && s.difference(h) <= const Duration(hours: 24)));
  }
  final on = dots.where((d) => d).length;
  final phrase = _phrases[top.key] ?? top.title.toLowerCase();

  return LitoReply(
    card: LitoCard(
      lead: mentioned || top.ratio >= 0.5 ? 'That matches your log.' : "Here's what your log shows.",
      dotsTitle: 'Bad nights followed by $phrase',
      dots: dots,
      dotsCaption: '$on of your last ${dots.length} bad nights',
      tip: _tips[top.key] ?? _tips['late_dinner']!,
      source: litoSource,
      link1: 'Track $symptom',
      link2: 'See the $on nights',
      triggerKey: top.key,
    ),
    text: '',
    next: const LitoState(),
    flagAnswers: answers,
    summary: state.summary,
  );
}
