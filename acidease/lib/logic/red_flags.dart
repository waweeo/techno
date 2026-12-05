/// Rule-based safety layer. Runs on every chat message and every symptom description before anything else.
/// A hit always leads to the warning screen, never to lifestyle tips.
class RedFlagHit {
  final String key;

  /// One plain line for "What worried me".
  final String reason;

  /// Fragment for the lead sentence, e.g. "it hurts to swallow".
  final String phrase;
  const RedFlagHit(this.key, this.reason, this.phrase);
}

class _Flag {
  final String key, reason, phrase;
  final List<RegExp> patterns;
  _Flag(this.key, this.reason, this.phrase, List<String> p) : patterns = p.map((s) => RegExp(s)).toList();
}

final _flags = <_Flag>[
  _Flag('swallow', 'Painful swallowing needs a check-up.', 'it hurts to swallow', [
    r"(hurts?|hurting|pain(ful)?|hard|difficult\w*|trouble|can'?t|cannot|struggl\w*|problem)\s+(to\s+|when\s+|while\s+|with\s+)?swallow",
    r'swallowing\s+(hurts|is\s+(painful|hard|difficult))',
    r'dysphagia|odynophagia',
    r'(hirap|masakit|mahirap)\s+(ang\s+|sa\s+|mag)?(lumunok|lunok|paglunok)',
  ]),
  _Flag('blood_vomit', 'Vomiting blood needs emergency care now.', 'you vomited blood', [
    r'(vomit\w*|threw\s+up|throwing\s+up)\s+(up\s+)?blood',
    r'blood\s+in\s+(my\s+)?vomit',
    r'(suka|nagsuka|sumuka|nagsusuka)\s+ng\s+dugo',
    r'dugo\s+sa\s+suka',
  ]),
  _Flag('vomit', 'Repeated vomiting should not be ignored. Changing habits is not enough here.', 'you vomited', [
    r'vomit\w*',
    r'throw(ing)?\s+up|threw\s+up',
    r'nagsuka|sumuka|nagsusuka|sumusuka|pagsusuka|suka\s+n[ga]n?g?\s+suka',
  ]),
  _Flag('stool', 'Black or bloody stools can mean bleeding. See a doctor today.', 'your stools look black or bloody', [
    r'(black|tarry|dark)\s+(stool|stools|poop|poo)',
    r'blood(y)?\s+(in\s+(my\s+)?)?(stool|stools|poop|poo)',
    r'(itim|maitim|dugo)\s+(na|sa)\s+(dumi|tae)',
  ]),
  _Flag(
    'chest',
    "Chest pain should be checked by a doctor right away. Don't assume it is reflux.",
    'you have chest pain',
    [
      r'chest\s+(pain|hurts|pressure|is\s+painful)',
      r'pain\s+in\s+(my\s+)?chest',
      r'sakit\s+(ng|sa)\s+(aking\s+)?dibdib',
      r'masakit\s+(ang|na)\s+dibdib',
    ],
  ),
  _Flag('breath', 'Trouble breathing needs emergency care now.', 'you have trouble breathing', [
    r"(trouble|hard|difficult\w*)\s+(to\s+)?breath\w*",
    r"can'?t\s+breathe|cannot\s+breathe",
    r'short(ness)?\s+of\s+breath',
    r'hirap\s+(huminga|sa\s+paghinga)|hindi\s+makahinga',
  ]),
  _Flag('weight', 'Losing weight without trying needs a check-up.', 'you are losing weight without trying', [
    r'(weight\s+loss|losing\s+weight|lost\s+weight)',
    r'pumapayat|bumaba\s+ang\s+timbang|pumayat',
  ]),
  _Flag('choke', 'Choking at night needs a check-up.', 'you choke at night', [
    r'chok(e|es|ing|ed)\s+(at\s+night|in\s+my\s+sleep|while\s+sleeping)',
    r'nabubulunan|nabulunan',
  ]),
];

const _negators = {
  'no',
  'not',
  'never',
  'without',
  'wala',
  'walang',
  'hindi',
  'di',
  "don't",
  'dont',
  "didn't",
  'didnt',
};

bool _negated(String text, int matchStart) {
  final before = text.substring(0, matchStart).split(RegExp(r'[^a-z\x27]+')).where((w) => w.isNotEmpty).toList();
  final window = before.length > 3 ? before.sublist(before.length - 3) : before;
  // A sentence break resets negation.
  final lastBreak = text.substring(0, matchStart).lastIndexOf(RegExp(r'[.!?;]'));
  if (lastBreak >= 0) {
    final sinceBreak = text
        .substring(lastBreak + 1, matchStart)
        .split(RegExp(r'[^a-z\x27]+'))
        .where((w) => w.isNotEmpty);
    return sinceBreak.toList().reversed.take(3).any(_negators.contains);
  }
  return window.any(_negators.contains);
}

/// Every warning sign found in [text]. Order follows severity in the list above.
List<RedFlagHit> detectRedFlags(String text) {
  final t = text.toLowerCase().replaceAll('’', "'");
  final hits = <RedFlagHit>[];
  for (final f in _flags) {
    for (final p in f.patterns) {
      final m = p.allMatches(t).where((m) => !_negated(t, m.start));
      if (m.isNotEmpty) {
        hits.add(RedFlagHit(f.key, f.reason, f.phrase));
        break;
      }
    }
  }
  // "Vomited blood" also matches plain vomiting; the blood sign already covers it.
  if (hits.any((h) => h.key == 'blood_vomit')) hits.removeWhere((h) => h.key == 'vomit');
  return hits;
}

/// Lead sentence for the warning screen, e.g. "You said it hurts to swallow and you vomited twice today."
String warningLead(List<RedFlagHit> hits, String original) {
  final o = original.toLowerCase();
  final phrases = hits.map((h) => h.key == 'vomit' && o.contains('twice') ? 'you vomited twice' : h.phrase).toList();
  final joined = phrases.length <= 1
      ? phrases.join()
      : '${phrases.sublist(0, phrases.length - 1).join(', ')} and ${phrases.last}';
  return 'You said $joined${o.contains('today') ? ' today' : ''}.';
}

/// The warning sign with [key] (e.g. 'stool'), as the warning screen shows it. Used when the user answers
/// "Yes" to a warning-sign question on the Report.
RedFlagHit redFlagFor(String key) {
  final f = _flags.firstWhere((f) => f.key == key);
  return RedFlagHit(f.key, f.reason, f.phrase);
}
