import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import 'common.dart';
import 'lito_mood.dart';
import 'playful.dart';

/// The log screen's color (Meal orange, Symptom red, Sleep violet, Stress teal), for the widgets inside it.
class LogAccent extends InheritedWidget {
  final Color color;
  const LogAccent({super.key, required this.color, required super.child});

  static Color of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LogAccent>()?.color ?? AE.cobalt;

  static Color? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LogAccent>()?.color;

  @override
  bool updateShouldNotify(LogAccent old) => old.color != color;
}

Color _darker(Color c, double by) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - by).clamp(0.0, 1.0)).toColor();
}

/// Page frame shared by the log screens: a colored header (back, "Step x of 3", icon and title), the form, and a
/// bottom button. Everything inside picks up [accent].
class LogScaffold extends StatelessWidget {
  final String title;
  final int? step;
  final List<Widget> children;
  final Widget? bottom;
  final VoidCallback? onBack;
  final Color accent;
  final IconData icon;
  const LogScaffold({
    super.key,
    required this.title,
    this.step,
    required this.children,
    this.bottom,
    this.onBack,
    this.accent = AE.cobalt,
    this.icon = LucideIcons.pencil,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return LogAccent(
      color: accent,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              // ---- Colored header ----
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, _darker(accent, 0.1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                ),
                child: Stack(
                  children: [
                    // Soft decorative bubbles.
                    Positioned(right: -40, top: -30, child: _Bubble(150, Colors.white.withValues(alpha: 0.1))),
                    Positioned(right: 70, bottom: -40, child: _Bubble(90, Colors.white.withValues(alpha: 0.08))),
                    Padding(
                      padding: EdgeInsets.fromLTRB(14, top + 8, 22, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Bouncy(
                                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                                  child: const Icon(LucideIcons.chevronLeft, size: 26, color: Colors.white),
                                ),
                              ),
                              const Spacer(),
                              if (step != null) ...[
                                Text(
                                  'Step $step of 3',
                                  style: AE.body(14.5, w: FontWeight.w700, color: Colors.white),
                                ),
                                const SizedBox(width: 10),
                                for (var i = 1; i <= 3; i++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    width: i == step ? 26 : 10,
                                    height: 10,
                                    margin: const EdgeInsets.only(left: 5),
                                    decoration: BoxDecoration(
                                      color: i <= step! ? Colors.white : Colors.white30,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 18),
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(17),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(icon, size: 26, color: accent),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: AE.display(34, color: Colors.white, spacing: -1, height: 1.05),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // ---- Form ----
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(0, 20, 0, 20),
                  children: [
                    for (final (i, c) in children.indexed)
                      Reveal(
                        index: i,
                        dy: 12,
                        child: c is FullBleed
                            ? c.child
                            : Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: c),
                      ),
                  ],
                ),
              ),
              if (bottom != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(22, 4, 22, 14 + MediaQuery.paddingOf(context).bottom),
                  child: bottom,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double size;
  final Color color;
  const _Bubble(this.size, this.color);
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A LogScaffold child that spans the full screen width (e.g. the meal tabs).
class FullBleed extends StatelessWidget {
  final Widget child;
  const FullBleed(this.child, {super.key});
  @override
  Widget build(BuildContext context) => child;
}

class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: AE.body(16.5, w: FontWeight.w800)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Calm → Severe picker: five tiles, each with Lito wearing that level's face. The picked one pops.
class LevelPicker extends StatelessWidget {
  final int? value;
  final ValueChanged<int> onChanged;
  final List<String> labels;
  const LevelPicker({super.key, required this.value, required this.onChanged, this.labels = AE.levelNames});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: Bouncy(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: Column(
                children: [
                  AnimatedContainer(
                    key: value == i ? const ValueKey('level-picked') : null,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    height: 84,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AE.levels[i].withValues(alpha: value == i ? 0.3 : 0.13),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: value == i ? AE.levels[i] : Colors.transparent, width: 2.5),
                      boxShadow: value == i
                          ? [
                              BoxShadow(
                                color: AE.levels[i].withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ]
                          : null,
                    ),
                    child: AnimatedScale(
                      scale: value == i ? 1.18 : (value == null ? 1 : 0.88),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.elasticOut,
                      child: Opacity(
                        opacity: value == null || value == i ? 1 : 0.55,
                        child: LitoStill(level: i, size: 38),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      style: AE.body(
                        14,
                        w: value == i ? FontWeight.w900 : FontWeight.w600,
                        color: value == i ? AE.ink : AE.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Segmented control with a white thumb that slides to the picked option (Portion).
class Segmented extends StatelessWidget {
  final List<String> options;
  final int value;
  final ValueChanged<int> onChanged;
  const Segmented({super.key, required this.options, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final n = options.length;
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AE.tile, borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            alignment: Alignment(n == 1 ? 0 : -1 + 2 * value / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: AE.ink.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(i);
                    },
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: AE.body(
                          16,
                          w: i == value ? FontWeight.w800 : FontWeight.w600,
                          color: i == value ? LogAccent.of(context) : AE.muted,
                        ),
                        child: Text(options[i]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pill chip for symptom names: tinted with the screen color and a check when picked.
class PickChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  const PickChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    final accent = LogAccent.of(context);
    return Bouncy(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.13) : AE.tile,
          border: Border.all(color: selected ? accent : AE.tile, width: 2),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(LucideIcons.check, size: 17, color: accent),
              const SizedBox(width: 6),
            ] else if (icon != null) ...[
              Icon(icon, size: 17, color: AE.ink),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AE.body(15.5, w: FontWeight.w700, color: selected ? _darker(accent, 0.12) : AE.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Today, 7:30 PM" pill that opens a time picker.
class TimeLink extends StatelessWidget {
  final DateTime at;
  final ValueChanged<DateTime> onChanged;
  const TimeLink({super.key, required this.at, required this.onChanged});
  @override
  Widget build(BuildContext context) => Bouncy(
    onTap: () async {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(at));
      if (t != null) onChanged(DateTime(at.year, at.month, at.day, t.hour, t.minute));
    },
    child: Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: BoxDecoration(color: AE.tile, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.clock, size: 15, color: LogAccent.of(context)),
          const SizedBox(width: 6),
          Text(
            'Today, ${clock12(at)}',
            style: AE.body(14, w: FontWeight.w700, color: AE.ink),
          ),
        ],
      ),
    ),
  );
}

/// Labeled switch in a soft card, used in the log screens.
class SwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  const SwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
  });
  @override
  Widget build(BuildContext context) {
    final accent = LogAccent.of(context);
    return Bouncy(
      pressedScale: 0.97,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: value ? accent.withValues(alpha: 0.11) : AE.tile,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 19, color: Colors.white),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AE.body(16.5, w: FontWeight.w800)),
                  if (subtitle != null) Text(subtitle!, style: AE.body(14, color: AE.muted, height: 1.35)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AeToggle(value: value, onChanged: onChanged, color: accent),
          ],
        ),
      ),
    );
  }
}
