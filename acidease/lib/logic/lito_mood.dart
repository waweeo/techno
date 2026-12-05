import 'dart:ui' show lerpDouble;

/// How Lito moves while idle at each level.
enum LitoMotion { hop, bob, sway, shiver, shake }

/// Lito's face as numbers, so faces can blend smoothly from one level to the next.
/// Pure data: the drawing lives in ui/widgets/lito_mood.dart.
class LitoFace {
  /// Mouth curve: 1 = big smile, 0 = flat, −1 = frown.
  final double smile;

  /// 0 = closed mouth line, 1 = open laughing mouth.
  final double openMouth;

  /// 0 = no eyebrows, 1 = strongly worried (inner ends raised).
  final double brows;

  /// Sweat drop on the forehead, 0–1.
  final double sweat;

  /// Tears under the eyes, 0–1.
  final double tears;

  /// Sparkles around Lito, 0–1.
  final double sparkles;

  /// Pink cheeks, 0–1.
  final double cheeks;

  /// Eyelids lowered (tired / sad), 0–1.
  final double lids;

  const LitoFace({
    required this.smile,
    this.openMouth = 0,
    this.brows = 0,
    this.sweat = 0,
    this.tears = 0,
    this.sparkles = 0,
    this.cheeks = 1,
    this.lids = 0,
  });

  static const _byLevel = [
    LitoFace(smile: 1.0, openMouth: 0.8, sparkles: 1, cheeks: 1), // Calm
    LitoFace(smile: 0.6, cheeks: 1), // Mild
    LitoFace(smile: 0.0, brows: 0.35, cheeks: 0.6, lids: 0.15), // Medium
    LitoFace(smile: -0.5, brows: 0.75, sweat: 1, cheeks: 0.4, lids: 0.25), // Strong
    LitoFace(smile: -0.9, brows: 1.0, sweat: 1, tears: 1, cheeks: 0.3, lids: 0.3), // Severe
  ];

  static LitoFace forLevel(int level) => _byLevel[level.clamp(0, 4)];

  static LitoMotion motionFor(int level) => LitoMotion.values[level.clamp(0, 4)];

  static LitoFace lerp(LitoFace a, LitoFace b, double t) {
    double l(double x, double y) => lerpDouble(x, y, t)!;
    return LitoFace(
      smile: l(a.smile, b.smile),
      openMouth: l(a.openMouth, b.openMouth),
      brows: l(a.brows, b.brows),
      sweat: l(a.sweat, b.sweat),
      tears: l(a.tears, b.tears),
      sparkles: l(a.sparkles, b.sparkles),
      cheeks: l(a.cheeks, b.cheeks),
      lids: l(a.lids, b.lids),
    );
  }
}

/// What Lito says when tapped on Today. Plain self-care only: never a medicine or a condition name.
List<String> _lines(int level, String dinnerBy) => switch (level.clamp(0, 4)) {
  0 => [
    'All calm today. Nice work!',
    'Feeling good? Log your meals so I can learn what keeps you calm.',
    'Hi! Tap Meal after you eat and I will watch for patterns.',
  ],
  1 => [
    'A little heartburn. Try to finish dinner by $dinnerBy tonight.',
    'Go easy on fried food and coffee for the rest of the day.',
    'Stay upright for a while after you eat. It helps.',
  ],
  2 => [
    'That is uncomfortable. A smaller, earlier dinner may help tonight.',
    'Try not to lie down for 2 to 3 hours after eating.',
    'Tell me more in Ask and I will check your log.',
  ],
  3 => [
    'Ouch. Skip big meals and lying down right after eating.',
    'Raising the head of your bed can help at night.',
    'If this keeps happening, it is worth asking a doctor.',
  ],
  _ => [
    'That is a lot. If it keeps up, please see a doctor.',
    'Chest pain, trouble breathing, or vomiting blood? Call 911 now.',
    'Open Report to bring a summary to your doctor.',
  ],
};

int litoLineCount(int level) => _lines(level, '').length;

/// The [tap]th line for [level], wrapping around.
String litoLine(int level, int tap, {required String dinnerBy}) {
  final l = _lines(level, dinnerBy);
  return l[tap % l.length];
}

/// One line per level, shown when the user taps that level on Today's bar.
String levelMeaning(int level) => const [
  'Calm: no symptoms today.',
  'Mild: a little heartburn, easy to live with.',
  'Medium: it bothers you and you notice it.',
  'Strong: hard to ignore, it gets in the way.',
  'Severe: very bad. Please see a doctor if it keeps up.',
][level.clamp(0, 4)];
