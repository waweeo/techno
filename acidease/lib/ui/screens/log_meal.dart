import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/log_parts.dart';
import '../widgets/playful.dart';

const builtInFoods = {
  'Fried chicken': 'food_fried_chicken',
  'Rice': 'food_rice',
  'Softdrink': 'food_softdrink',
  'Coffee': 'food_coffee',
  'Sinigang': 'food_sinigang',
};

const _mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

String defaultMealType(DateTime t) {
  final m = t.hour * 60 + t.minute;
  if (m < 10 * 60 + 30) return 'Breakfast';
  if (m < 15 * 60) return 'Lunch';
  if (m < 17 * 60 + 30) return 'Snack';
  return 'Dinner';
}

/// When the "How did you feel afterward?" symptom happened: 30 min after the meal, but never later than now
/// (and never before the meal itself).
DateTime symptomTimeAfterMeal(DateTime meal, DateTime now) {
  final t = meal.add(const Duration(minutes: 30));
  if (!t.isAfter(now)) return t;
  return now.isAfter(meal) ? now : meal;
}

/// Figure 8, left. Step 1 = what/portion/feeling, step 2 = what the feeling was, step 3 = saved.
class LogMealScreen extends StatefulWidget {
  const LogMealScreen({super.key});
  @override
  State<LogMealScreen> createState() => _LogMealScreenState();
}

class _LogMealScreenState extends State<LogMealScreen> {
  late DateTime _at;
  late String _type;
  final _foods = <String>[];
  int _portion = 1;
  int? _feeling;
  int _step = 1;
  String _symptom = 'Heartburn';
  bool _antacid = false;

  @override
  void initState() {
    super.initState();
    _at = context.read<AppState>().now;
    _type = defaultMealType(_at);
  }

  Future<void> _addCustom() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Something else?', style: AE.display(24)),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'e.g. Lugaw, Pancit canton'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Add')),
        ],
      ),
    );
    final n = name?.trim() ?? '';
    if (n.isEmpty || !mounted) return;
    final label = n[0].toUpperCase() + n.substring(1);
    final app = context.read<AppState>();
    if (!builtInFoods.containsKey(label) && !app.settings.customFoods.contains(label)) {
      await app.updateSettings(app.settings.copyWith(customFoods: [...app.settings.customFoods, label]));
    }
    setState(() => _foods.contains(label) ? null : _foods.add(label));
  }

  Future<void> _saveMeal() async {
    final app = context.read<AppState>();
    await app.add(
      Entry(
        kind: EntryKind.meal,
        at: _at,
        label: _foods.join(', '),
        extra: {'mealType': _type, 'portion': _portion, 'foods': List<String>.from(_foods)},
      ),
    );
    setState(() => _step = (_feeling ?? 0) >= 1 ? 2 : 3);
  }

  Future<void> _saveSymptom() async {
    final app = context.read<AppState>();
    await app.add(
      Entry(
        kind: EntryKind.symptom,
        at: symptomTimeAfterMeal(_at, app.now),
        label: _symptom,
        level: _feeling!,
        extra: {'antacid': _antacid},
      ),
    );
    setState(() => _step = 3);
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case 2:
        return _stepTwo();
      case 3:
        return _stepThree();
      default:
        return _stepOne();
    }
  }

  Widget _stepOne() {
    final custom = context.watch<AppState>().settings.customFoods;
    final tiles = <Widget>[
      for (final f in builtInFoods.keys)
        _FoodTile(label: f, image: builtInFoods[f], selected: _foods.contains(f), onTap: () => _toggle(f)),
      for (final f in custom) _FoodTile(label: f, selected: _foods.contains(f), onTap: () => _toggle(f)),
      _SomethingElseTile(onTap: _addCustom),
    ];
    return LogScaffold(
      title: 'Log a meal',
      accent: AE.orange,
      icon: LucideIcons.utensils,
      step: 1,
      bottom: SizedBox(
        width: double.infinity,
        child: PrimaryButton('Save meal', onTap: _foods.isEmpty ? null : _saveMeal, height: 56),
      ),
      children: [
        // Meal type tabs
        FullBleed(
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final t in _mealTypes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Bouncy(
                      onTap: () => setState(() => _type = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: t == _type ? AE.orange : AE.tile,
                          borderRadius: BorderRadius.circular(40),
                          boxShadow: t == _type
                              ? [
                                  BoxShadow(
                                    color: AE.orange.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_mealIcon(t), size: 16, color: t == _type ? Colors.white : AE.muted),
                            const SizedBox(width: 6),
                            Text(
                              t,
                              style: AE.body(15.5, w: FontWeight.w800, color: t == _type ? Colors.white : AE.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        SectionLabel(
          'What did you eat or drink?',
          trailing: TimeLink(at: _at, onChanged: (t) => setState(() => _at = t)),
        ),
        GridView.count(
          padding: EdgeInsets.zero,
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
          children: tiles,
        ),
        const SizedBox(height: 22),
        const SectionLabel('Portion'),
        Segmented(
          options: const ['Small', 'Regular', 'Large'],
          value: _portion,
          onChanged: (v) => setState(() => _portion = v),
        ),
        const SizedBox(height: 22),
        const SectionLabel('How did you feel afterward?'),
        LevelPicker(value: _feeling, onChanged: (v) => setState(() => _feeling = _feeling == v ? null : v)),
      ],
    );
  }

  void _toggle(String f) => setState(() => _foods.contains(f) ? _foods.remove(f) : _foods.add(f));

  Widget _stepTwo() {
    final app = context.watch<AppState>();
    final names = [...builtInSymptoms, ...app.settings.customSymptoms];
    return LogScaffold(
      title: 'What did you feel?',
      accent: AE.orange,
      icon: LucideIcons.flame,
      step: 2,
      onBack: () => setState(() => _step = 1),
      bottom: SizedBox(
        width: double.infinity,
        child: PrimaryButton('Save symptom', onTap: _saveSymptom),
      ),
      children: [
        Text(
          'You said ${AE.levelNames[_feeling!].toLowerCase()} after ${_type.toLowerCase()}.',
          style: AE.body(16, color: AE.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in names)
              PickChip(label: n, selected: _symptom == n, onTap: () => setState(() => _symptom = n)),
          ],
        ),
        const SizedBox(height: 18),
        SwitchRow(
          title: 'I took an antacid',
          icon: LucideIcons.pill,
          value: _antacid,
          onChanged: (v) => setState(() => _antacid = v),
        ),
      ],
    );
  }

  Widget _stepThree() {
    final late = _at.hour >= 21;
    final fried = _foods.any((f) => f.toLowerCase().contains('fried'));
    final tip = late
        ? 'Late meals are a common trigger. Try to stay upright for 2 to 3 hours before lying down.'
        : fried
        ? 'Fried food is a common trigger. I will watch if it shows up in your pattern.'
        : 'The more you log, the sooner I can find your personal triggers.';
    return LogScaffold(
      title: 'Saved!',
      accent: AE.green,
      icon: LucideIcons.partyPopper,
      step: 3,
      onBack: () => Navigator.pop(context),
      bottom: SizedBox(
        width: double.infinity,
        child: PrimaryButton('Done', onTap: () => Navigator.pop(context)),
      ),
      children: [
        // A check that pops in, then the summary.
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AE.green,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AE.green.withValues(alpha: 0.4), blurRadius: 22, offset: const Offset(0, 8)),
                ],
              ),
              child: const Icon(LucideIcons.check, size: 50, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AE.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: AE.orange, borderRadius: BorderRadius.circular(13)),
                child: Icon(_mealIcon(_type), size: 20, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$_type · ${clock12(_at)}\n',
                        style: AE.body(16.5, w: FontWeight.w800),
                      ),
                      TextSpan(
                        text: _foods.join(', ').toLowerCase(),
                        style: AE.body(15.5, color: AE.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            LitoStill(level: _feeling ?? 0, size: 56),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFE6EDFD),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                    bottomLeft: Radius.circular(6),
                  ),
                ),
                child: Text(tip, style: AE.body(16, w: FontWeight.w600, height: 1.4)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

IconData _mealIcon(String type) => switch (type) {
  'Breakfast' => LucideIcons.coffee,
  'Lunch' => LucideIcons.sun,
  'Dinner' => LucideIcons.moon,
  _ => LucideIcons.cookie,
};

class _FoodTile extends StatelessWidget {
  final String label;
  final String? image;
  final bool selected;
  final VoidCallback onTap;
  const _FoodTile({required this.label, this.image, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Opaque tints so the food pictures (multiplied onto the surface) blend in.
    final surface = selected ? const Color(0xFFFDE6CF) : AE.tile;
    return Bouncy(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: surface,
          border: Border.all(color: selected ? AE.orange : surface, width: 2.5),
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? [BoxShadow(color: AE.orange.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 5))]
              : null,
        ),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: AnimatedScale(
                    scale: selected ? 1.08 : 1,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.elasticOut,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: image != null
                          ? AeImage(image!, surface: surface)
                          : const Center(child: Icon(LucideIcons.utensils, size: 34, color: AE.muted)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AE.body(15, w: FontWeight.w800),
                  ),
                ),
              ],
            ),
            Positioned(
              right: 7,
              top: 7,
              child: AnimatedScale(
                scale: selected ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(color: AE.orange, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SomethingElseTile extends StatelessWidget {
  final VoidCallback onTap;
  const _SomethingElseTile({required this.onTap});
  @override
  Widget build(BuildContext context) => Bouncy(
    onTap: onTap,
    child: CustomPaint(
      painter: _DashedBorder(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: AE.orange.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: const Icon(LucideIcons.plus, size: 24, color: AE.orange),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Something else?', maxLines: 1, style: AE.body(15, w: FontWeight.w800)),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rr = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(20)).deflate(1.5);
    final path = Path()..addRRect(rr);
    final p = Paint()
      ..color = AE.orange.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, d + 6), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder o) => false;
}
