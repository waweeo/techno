import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models.dart';
import '../../logic/red_flags.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/log_parts.dart';
import '../widgets/playful.dart';
import 'warning.dart';

/// Log a symptom: which one, how strong, antacid, optional own words (checked for warning signs).
class LogSymptomScreen extends StatefulWidget {
  const LogSymptomScreen({super.key});
  @override
  State<LogSymptomScreen> createState() => _LogSymptomScreenState();
}

class _LogSymptomScreenState extends State<LogSymptomScreen> {
  late DateTime _at;
  String _symptom = 'Heartburn';
  int? _level;
  bool _antacid = false;
  final _words = TextEditingController();

  @override
  void initState() {
    super.initState();
    _at = context.read<AppState>().now;
  }

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<void> _addCustom() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Another symptom', style: AE.display(24)),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'e.g. Bloating'),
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
    if (!builtInSymptoms.contains(label) && !app.settings.customSymptoms.contains(label)) {
      await app.updateSettings(app.settings.copyWith(customSymptoms: [...app.settings.customSymptoms, label]));
    }
    setState(() => _symptom = label);
  }

  Future<void> _save() async {
    final words = _words.text.trim();
    final app = context.read<AppState>();
    await app.add(
      Entry(
        kind: EntryKind.symptom,
        at: _at,
        label: _symptom,
        level: _level!,
        extra: {'antacid': _antacid, if (words.isNotEmpty) 'ownWords': words},
      ),
    );
    if (!mounted) return;
    final hits = detectRedFlags(words);
    if (hits.isNotEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => WarningScreen(hits: hits, original: words),
        ),
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = [...builtInSymptoms, ...context.watch<AppState>().settings.customSymptoms];
    return LogScaffold(
      title: 'Log a symptom',
      accent: AE.red,
      icon: LucideIcons.flame,
      bottom: SizedBox(
        width: double.infinity,
        child: PrimaryButton('Save symptom', onTap: _level == null ? null : _save),
      ),
      children: [
        SectionLabel(
          'What do you feel?',
          trailing: TimeLink(at: _at, onChanged: (t) => setState(() => _at = t)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in names)
              PickChip(label: n, selected: _symptom == n, onTap: () => setState(() => _symptom = n)),
            PickChip(label: 'Other', icon: LucideIcons.plus, selected: false, onTap: _addCustom),
          ],
        ),
        const SizedBox(height: 24),
        const SectionLabel('How strong is it?'),
        LevelPicker(value: _level, onChanged: (v) => setState(() => _level = v)),
        const SizedBox(height: 18),
        SwitchRow(
          title: 'I took an antacid',
          icon: LucideIcons.pill,
          value: _antacid,
          onChanged: (v) => setState(() => _antacid = v),
        ),
        const SizedBox(height: 14),
        const SectionLabel('In your own words (optional)'),
        TextField(
          controller: _words,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          style: AE.body(16.5),
          decoration: _fieldDecoration('e.g. Throat tightness when lying down'),
        ),
      ],
    );
  }
}

InputDecoration _fieldDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: AE.body(16, color: AE.faint),
  filled: true,
  fillColor: AE.tile,
  contentPadding: const EdgeInsets.all(14),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AE.red, width: 2),
  ),
);

/// Log last night's sleep.
class LogSleepScreen extends StatefulWidget {
  const LogSleepScreen({super.key});
  @override
  State<LogSleepScreen> createState() => _LogSleepScreenState();
}

class _LogSleepScreenState extends State<LogSleepScreen> {
  double _hours = 7;
  bool _layDown = false;

  @override
  Widget build(BuildContext context) {
    final h = _hours;
    final label = h == h.roundToDouble() ? '${h.toInt()} h' : '${h.floor()}½ h';
    return LogScaffold(
      title: 'Log sleep',
      accent: AE.violet,
      icon: LucideIcons.moon,
      bottom: SizedBox(
        width: double.infinity,
        child: PrimaryButton(
          'Save sleep',
          onTap: () async {
            final app = context.read<AppState>();
            final now = app.now;
            await app.add(
              Entry(
                kind: EntryKind.sleep,
                at: DateTime(now.year, now.month, now.day, 6, 30).isAfter(now)
                    ? now
                    : DateTime(now.year, now.month, now.day, 6, 30),
                label: 'Sleep $label',
                extra: {'hours': _hours, 'layDownAfterEating': _layDown},
              ),
            );
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ),
      children: [
        const SectionLabel('How long did you sleep last night?'),
        // Night-sky card: the moon fills up with the hours slept.
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2B1B5E), Color(0xFF4A2C9A), AE.violet],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: AE.violet.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: CustomPaint(
            painter: _StarsPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 160),
                              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                              child: Text(
                                label,
                                key: ValueKey(label),
                                style: AE.display(60, color: Colors.white, spacing: -2),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Pill(
                              _hours < 6 ? 'Short night' : (_hours < 7 ? 'Okay night' : 'Well rested'),
                              icon: _hours < 6 ? LucideIcons.triangleAlert : LucideIcons.sparkles,
                              color: _hours < 6 ? const Color(0xFFB4540A) : AE.violet,
                              bg: _hours < 6 ? const Color(0xFFFFE1C2) : Colors.white,
                            ),
                          ],
                        ),
                      ),
                      _Moon(fill: ((_hours - 2) / 10).clamp(0.0, 1.0)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: Colors.white,
                      overlayColor: Colors.white24,
                      activeTickMarkColor: AE.violet.withValues(alpha: 0.5),
                      inactiveTickMarkColor: Colors.white30,
                      trackHeight: 8,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13),
                    ),
                    child: Slider(
                      value: _hours,
                      min: 2,
                      max: 12,
                      divisions: 20,
                      onChanged: (v) {
                        if (v != _hours) HapticFeedback.selectionClick();
                        setState(() => _hours = v);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SwitchRow(
          icon: LucideIcons.bedDouble,
          title: 'Lay down within 2 h of eating',
          subtitle: 'Lying down soon after a meal can bring reflux up.',
          value: _layDown,
          onChanged: (v) => setState(() => _layDown = v),
        ),
      ],
    );
  }
}

/// Log today's stress level.
class LogStressScreen extends StatefulWidget {
  const LogStressScreen({super.key});
  @override
  State<LogStressScreen> createState() => _LogStressScreenState();
}

class _LogStressScreenState extends State<LogStressScreen> {
  int? _level;
  static const _labels = ['Relaxed', 'Okay', 'Busy', 'Stressed', 'Very'];

  @override
  Widget build(BuildContext context) => LogScaffold(
    title: 'Log stress',
    accent: AE.teal,
    icon: LucideIcons.zap,
    bottom: SizedBox(
      width: double.infinity,
      child: PrimaryButton(
        'Save stress',
        onTap: _level == null
            ? null
            : () async {
                final app = context.read<AppState>();
                await app.add(
                  Entry(kind: EntryKind.stress, at: app.now, label: 'Stress: ${_labels[_level!]}', level: _level!),
                );
                if (context.mounted) Navigator.pop(context);
              },
      ),
    ),
    children: [
      const SectionLabel('How stressed do you feel today?'),
      LevelPicker(value: _level, labels: _labels, onChanged: (v) => setState(() => _level = v)),
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.fromLTRB(10, 12, 16, 12),
        decoration: BoxDecoration(color: AE.teal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            const SizedBox(width: 60, child: Center(child: LitoStill(level: 0, size: 48))),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Stress can make heartburn feel stronger. Logging it helps Lito see if it plays a part for you.',
                style: AE.body(15, w: FontWeight.w600, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// A moon that fills from a thin crescent to full as the hours go up.
class _Moon extends StatelessWidget {
  final double fill;
  const _Moon({required this.fill});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: fill),
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => CustomPaint(size: const Size(92, 92), painter: _MoonPainter(v)),
  );
}

class _MoonPainter extends CustomPainter {
  final double v;
  _MoonPainter(this.v);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width * 0.36;
    canvas.drawCircle(c, r * 1.35, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.12 + 0.18 * v));
    final moon = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    // The shadow slides off the moon as v goes from 0 (crescent) to 1 (full).
    final shadow = Path()..addOval(Rect.fromCircle(center: c.translate(-r * 0.55 - r * 1.6 * v, -r * 0.15), radius: r));
    canvas.drawPath(Path.combine(PathOperation.difference, moon, shadow), Paint()..color = const Color(0xFFFFE680));
    canvas.drawCircle(c.translate(r * 0.3, r * 0.25), r * 0.13, Paint()..color = const Color(0xFFF2CF4E));
  }

  @override
  bool shouldRepaint(_MoonPainter o) => o.v != v;
}

/// Little stars on the sleep card.
class _StarsPainter extends CustomPainter {
  static const _stars = [
    (0.55, 0.12, 1.6),
    (0.62, 0.32, 1.1),
    (0.48, 0.55, 1.3),
    (0.9, 0.1, 1.2),
    (0.95, 0.62, 1.5),
    (0.35, 0.08, 1.0),
    (0.72, 0.78, 1.0),
    (0.08, 0.86, 1.2),
  ];
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (final (x, y, r) in _stars) {
      canvas.drawCircle(Offset(x * s.width, y * s.height), r * 1.4, p);
    }
  }

  @override
  bool shouldRepaint(_StarsPainter o) => false;
}
