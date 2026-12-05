import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models.dart';
import '../../logic/reading.dart';
import '../theme.dart';
import 'common.dart';

/// Shared "playful and alive" building blocks: squishy buttons, numbers that count up,
/// staggered entrances, rounded sheets and the dinner-time wheel.

bool _still(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Squishes when pressed and springs back, with a light haptic tick.
class Bouncy extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;

  /// Squish even without [onTap], for a child that handles its own taps (e.g. a FilledButton).
  final bool squish;
  const Bouncy({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.93,
    this.squish = false,
  });

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.squish || widget.onTap != null || widget.onLongPress != null;
    final scaled = AnimatedScale(
      scale: _down ? widget.pressedScale : 1,
      duration: Duration(milliseconds: _down ? 90 : 320),
      curve: _down ? Curves.easeOut : Curves.elasticOut,
      child: widget.child,
    );
    // Raw pointer events for the press look, so it works whatever wins the tap.
    return Listener(
      onPointerDown: enabled ? (_) => _set(true) : null,
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: widget.onTap == null && widget.onLongPress == null
          ? scaled
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapCancel: () => _set(false),
              onTap: widget.onTap == null
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      widget.onTap!();
                    },
              onLongPress: widget.onLongPress,
              child: scaled,
            ),
    );
  }
}

/// A whole number that counts up to [value] (and glides when it changes).
class CountUp extends StatelessWidget {
  final int value;
  final TextStyle style;
  final String suffix;
  final Duration duration;
  const CountUp(
    this.value, {
    super.key,
    required this.style,
    this.suffix = '',
    this.duration = const Duration(milliseconds: 700),
  });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: _still(context) ? Duration.zero : duration,
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text('${v.round()}$suffix', style: style),
  );
}

/// Fades and slides its child in, [index] steps after the first item (no timers, so tests stay simple).
class Reveal extends StatefulWidget {
  final int index;
  final Widget child;
  final double dy;
  const Reveal({super.key, this.index = 0, this.dy = 18, required this.child});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  static const _step = 55, _run = 380;
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    final delay = _step * widget.index.clamp(0, 10);
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: delay + _run),
    );
    _a = CurvedAnimation(
      parent: _c,
      curve: Interval(delay / (delay + _run), 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed) {
      _still(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (_, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(offset: Offset(0, (1 - _a.value) * widget.dy), child: child),
    ),
    child: widget.child,
  );
}

/// Rounded white bottom sheet with a grab handle.
Future<T?> showAeSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  builder: (c) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.8),
    child: Padding(padding: EdgeInsets.fromLTRB(24, 0, 24, 18 + MediaQuery.paddingOf(c).bottom), child: builder(c)),
  ),
);

/// Small rounded label, e.g. "4-day streak".
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color, bg;
  const Pill(this.text, {super.key, this.icon, this.color = AE.ink, this.bg = AE.tile});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(11, 7, 13, 7),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(40)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: 6)],
        Text(
          text,
          style: AE.body(14, w: FontWeight.w800, color: color),
        ),
      ],
    ),
  );
}

/// Section heading used on every tab.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(text, style: AE.display(22, spacing: -0.4))),
        ?trailing,
      ],
    ),
  );
}

/// Wheel picker for "Finish dinner by". Bedtime follows (dinner + 2½ h).
Future<void> pickDinnerTime(BuildContext context) async {
  final app = context.read<AppState>();
  final d = app.settings.dinnerMinutes;
  var picked = DateTime(2026, 1, 1, d ~/ 60, d % 60);
  final ok = await showAeSheet<bool>(
    context,
    (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Finish dinner by', style: AE.display(28)),
        const SizedBox(height: 4),
        Text('I will remind you then. Bedtime is 2½ hours later.', style: AE.body(15.5, color: AE.muted)),
        SizedBox(
          height: 190,
          child: CupertinoTheme(
            data: CupertinoThemeData(
              textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: AE.display(26, spacing: -0.5)),
            ),
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.time,
              initialDateTime: picked,
              minuteInterval: 1,
              onDateTimeChanged: (t) {
                HapticFeedback.selectionClick();
                picked = t;
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: PrimaryButton('Save', onTap: () => Navigator.pop(c, true)),
        ),
      ],
    ),
  );
  if (ok == true) {
    await app.updateSettings(
      app.settings.copyWith(bedtimeMinutes: (picked.hour * 60 + picked.minute + 150) % (24 * 60)),
    );
  }
}

/// Color, icon, title and detail for a logged entry (shared by Today's timeline and the Patterns day sheet).
(Color, IconData, String, String?) entryLook(Entry e) => switch (e.kind) {
  EntryKind.meal => (AE.orange, LucideIcons.utensils, e.mealType ?? 'Meal', e.label),
  EntryKind.symptom => (AE.levels[e.level.clamp(0, 4)], LucideIcons.flame, e.label, levelName(e.level)),
  EntryKind.sleep => (
    AE.violet,
    LucideIcons.moon,
    'Slept ${e.hours.toStringAsFixed(e.hours % 1 == 0 ? 0 : 1)} h',
    null,
  ),
  EntryKind.stress => (AE.teal, LucideIcons.zap, 'Stress', levelName(e.level)),
};

/// A tinted card for one logged entry, with an optional time on the right.
class EntryCard extends StatelessWidget {
  final Entry entry;
  final bool showTime;
  const EntryCard(this.entry, {super.key, this.showTime = false});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final (color, icon, title, detail) = entryLook(e);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 17, color: Colors.white),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: title,
                    style: AE.body(16, w: FontWeight.w800),
                  ),
                  if (detail != null)
                    TextSpan(
                      text: e.kind == EntryKind.meal ? '\n${detail.toLowerCase()}' : '  $detail',
                      style: AE.body(15, w: FontWeight.w500, color: AE.muted),
                    ),
                ],
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showTime)
            Text(
              clock12(e.at),
              style: AE.body(13.5, w: FontWeight.w700, color: AE.muted),
            ),
        ],
      ),
    );
  }
}
