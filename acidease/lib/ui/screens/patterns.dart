import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../logic/insights.dart';
import '../../logic/patterns.dart';
import '../../logic/reading.dart';
import '../theme.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';

Color barColor(double ratio) => ratio >= 0.6
    ? AE.red
    : ratio >= 0.5
    ? AE.orange
    : ratio >= 0.35
    ? AE.yellow
    : AE.green;

const _moodLines = [
  "A calm month. Keep doing what you're doing!",
  'Only a few rough days. Nice.',
  "Some rough days. Let's find out why.",
  "A tough month. Let's find out why.",
  'A hard month. Please see a doctor if it keeps up.',
];

IconData _triggerIcon(String key) => switch (key) {
  'late_dinner' => LucideIcons.clock,
  'fried' => LucideIcons.drumstick,
  'coffee_empty' => LucideIcons.coffee,
  'short_sleep' => LucideIcons.moon,
  'softdrink' => LucideIcons.cupSoda,
  'large_portion' => LucideIcons.utensils,
  'stress' => LucideIcons.zap,
  _ => LucideIcons.sparkles,
};

/// Patterns: Lito's 4-week mood, a tappable calendar, expandable triggers and a 7-day experiment.
class PatternsScreen extends StatelessWidget {
  const PatternsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final now = app.now;
    final days = heartburnDays(app.entries, now);
    final mood = patternMood(days);
    final cells = calendarLevels(app.entries, now);
    final ts = triggers(app.entries, now).where((t) => t.total > 0).take(4).toList();
    final strongest = ts.where((t) => t.followed > 0).firstOrNull;
    final exKey = app.settings.experimentKey;
    final exStart = app.settings.experimentStart;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.paddingOf(context).bottom),
          children: [
            Row(
              children: [Expanded(child: Text('Patterns', style: AE.display(40, spacing: -1.2)))],
            ),
            const SizedBox(height: 14),
            Reveal(
              child: _MoodCard(
                days: days,
                mood: mood,
                empty: !app.entries.any((e) => now.difference(e.at).inDays < 28),
              ),
            ),
            if (exKey != null && exStart != null) ...[
              const SizedBox(height: 14),
              Reveal(
                index: 1,
                child: _ExperimentCard(keyName: exKey, start: exStart),
              ),
            ],
            const SizedBox(height: 24),
            const SectionTitle('Last 4 weeks'),
            _Calendar(cells: cells, now: now),
            const SizedBox(height: 10),
            const _Legend(),
            const SizedBox(height: 26),
            if (ts.isEmpty)
              const _EmptyPatterns()
            else ...[
              SectionTitle(
                'What came before symptoms',
                trailing: Text(
                  'tap one',
                  style: AE.body(13.5, w: FontWeight.w600, color: AE.faint),
                ),
              ),
              for (final (i, t) in ts.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Reveal(index: 2 + i, child: _TriggerCard(t)),
                ),
              const SizedBox(height: 6),
              _LitoTip(
                strongest == null
                    ? 'No habit has been followed by symptoms yet. Keep logging and I will look again.'
                    : '${_tipSubject(strongest.key)} your strongest pattern. A pattern is not proof, so test it: '
                          '${_tipTest(strongest.key)} for a week.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  final int days, mood;

  /// Nothing logged in the last 28 days: there is no month to judge yet.
  final bool empty;
  const _MoodCard({required this.days, required this.mood, this.empty = false});

  @override
  Widget build(BuildContext context) {
    final c = AE.levels[mood];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.fromLTRB(20, 18, 8, 14),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(28)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    CountUp(
                      days,
                      style: AE.display(80, color: days > 0 ? AE.red : AE.green, spacing: -3, height: 0.95),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('of 28\ndays', style: AE.body(16, w: FontWeight.w800, height: 1.1)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('had heartburn', style: AE.body(17, w: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  empty
                      ? "Nothing logged yet. Log your meals and symptoms and I will watch the month for you."
                      : _moodLines[mood],
                  style: AE.body(14.5, w: FontWeight.w600, color: AE.muted, height: 1.35),
                ),
              ],
            ),
          ),
          LitoMood(level: mood, size: 112),
        ],
      ),
    );
  }
}

class _Calendar extends StatelessWidget {
  final List<int> cells;
  final DateTime now;
  const _Calendar({required this.cells, required this.now});

  @override
  Widget build(BuildContext context) {
    final start = calendarStart(now);
    final today = dayOf(now);
    return Column(
      children: [
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: AE.body(13.5, w: FontWeight.w700, color: AE.faint),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var r = 0; r < 4; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: c < 6 ? 7 : 0),
                      child: () {
                        final i = r * 7 + c;
                        final day = DateTime(start.year, start.month, start.day + i);
                        final future = day.isAfter(today);
                        final isToday = day == today;
                        final l = cells[i];
                        final cell = AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: future ? const Color(0xFFF6F7F9) : (l < 0 ? AE.track : AE.levels[l]),
                            borderRadius: BorderRadius.circular(11),
                            border: isToday ? Border.all(color: AE.ink, width: 2.5) : null,
                          ),
                          child: Text(
                            '${day.day}',
                            style: AE.body(
                              13,
                              w: FontWeight.w800,
                              color: future
                                  ? AE.faint.withValues(alpha: 0.5)
                                  : (l >= 3 ? Colors.white : AE.ink.withValues(alpha: 0.55)),
                            ),
                          ),
                        );
                        return Reveal(
                          index: r + c,
                          dy: 10,
                          child: future
                              ? cell
                              : Bouncy(
                                  key: ValueKey('cal-$i'),
                                  pressedScale: 0.85,
                                  onTap: () => _openDay(context, day),
                                  child: cell,
                                ),
                        );
                      }(),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  void _openDay(BuildContext context, DateTime day) {
    final app = context.read<AppState>();
    final list = entriesOn(app.entries, day);
    final worst = list
        .where((e) => e.level >= 1 && e.label != 'Stress')
        .fold<int>(-1, (m, e) => e.level > m ? e.level : m);
    showAeSheet<void>(
      context,
      (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(DateFormat('EEEE, d MMM').format(day), style: AE.display(26))),
              Pill(
                worst < 1 ? 'No symptoms' : AE.levelNames[worst],
                color: worst >= 3 ? Colors.white : AE.ink,
                bg: worst < 1 ? AE.tile : AE.levels[worst],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text('Nothing was logged this day.', style: AE.body(16, color: AE.muted)),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (i, e) in list.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Reveal(index: i, child: EntryCard(e, showTime: true)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 6,
    children: [
      for (final (c, l) in [(AE.track, 'None'), for (var i = 1; i < 5; i++) (AE.levels[i], AE.levelNames[i])])
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(width: 5),
            Text(
              l,
              style: AE.body(12.5, w: FontWeight.w700, color: AE.muted),
            ),
          ],
        ),
    ],
  );
}

/// One habit: tap to see each time it happened and whether a symptom followed, and to start a 7-day test.
class _TriggerCard extends StatefulWidget {
  final Trigger t;
  const _TriggerCard(this.t);
  @override
  State<_TriggerCard> createState() => _TriggerCardState();
}

class _TriggerCardState extends State<_TriggerCard> {
  bool _open = false;

  Future<void> _start() async {
    final app = context.read<AppState>();
    HapticFeedback.mediumImpact();
    await app.updateSettings(app.settings.copyWith(experimentKey: widget.t.key, experimentStart: dayOf(app.now)));
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final app = context.watch<AppState>();
    final color = barColor(t.ratio);
    final running = app.settings.experimentKey == t.key;
    return Bouncy(
      key: ValueKey('trigger-${t.key}'),
      pressedScale: 0.98,
      onTap: () => setState(() => _open = !_open),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 16),
        decoration: BoxDecoration(
          color: _open ? color.withValues(alpha: 0.12) : AE.tile,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                  child: Icon(_triggerIcon(t.key), size: 19, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AE.body(16.5, w: FontWeight.w800),
                  ),
                ),
                Text('${t.followed} of ${t.total}', style: AE.body(16.5, w: FontWeight.w900)),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: const Icon(LucideIcons.chevronDown, size: 20, color: AE.muted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: Stack(
                  children: [
                    const Positioned.fill(child: ColoredBox(color: Color(0xFFE3E6EB))),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: t.ratio.clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => FractionallySizedBox(
                        widthFactor: v,
                        heightFactor: 1,
                        child: ColoredBox(color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: !_open
                  ? const SizedBox(width: double.infinity)
                  : _Details(t: t, color: color, running: running, onStart: _start),
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  final Trigger t;
  final Color color;
  final bool running;
  final VoidCallback onStart;
  const _Details({required this.t, required this.color, required this.running, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final flags = followedFlags(app.entries, t.times);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Each time, and if a symptom came within a day:',
            style: AE.body(14, w: FontWeight.w600, color: AE.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 8,
            children: [
              for (final (i, time) in t.times.indexed)
                Reveal(
                  index: i,
                  dy: 8,
                  child: Column(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: flags[i] ? color : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: flags[i] ? null : Border.all(color: AE.line, width: 1.5),
                        ),
                        child: Icon(
                          flags[i] ? LucideIcons.flame : LucideIcons.check,
                          size: 15,
                          color: flags[i] ? Colors.white : AE.green,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('d/M').format(time),
                        style: AE.body(11, w: FontWeight.w700, color: AE.muted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (running)
            const Pill('Your 7-day test is running above', icon: LucideIcons.flaskConical, color: AE.violet)
          else
            Bouncy(
              onTap: onStart,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AE.ink, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.flaskConical, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      'Try it for a week',
                      style: AE.body(16, w: FontWeight.w800, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The running "try it for a week" test: one bubble per day.
class _ExperimentCard extends StatelessWidget {
  final String keyName;
  final DateTime start;
  const _ExperimentCard({required this.keyName, required this.start});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final n = experimentDayNumber(start, app.now);
    final states = experimentDays(keyName, start, app.entries, app.now);
    final kept = states.where((s) => s == DayState.kept).length;
    final done = n > 7;
    Future<void> stop() => app.updateSettings(app.settings.copyWith(clearExperiment: true));
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CE0), AE.violet, Color(0xFF5A33A8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: AE.violet.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.flaskConical, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  done ? 'Test finished' : 'Your 7-day test',
                  style: AE.body(14.5, w: FontWeight.w800, color: Colors.white70),
                ),
              ),
              Pill(
                done ? 'Done!' : 'Day $n of 7',
                color: AE.violet,
                bg: Colors.white,
                icon: done ? LucideIcons.partyPopper : null,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(experimentTitle(keyName), style: AE.display(26, color: Colors.white)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (i, s) in states.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: _DayBubble(s, i + 1)),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  done
                      ? 'You kept it $kept of 7 days. Check your calendar to see if it helped.'
                      : 'Kept $kept so far. Log your meals so I can check each day.',
                  style: AE.body(14, w: FontWeight.w600, color: Colors.white, height: 1.35),
                ),
              ),
              TextButton(
                onPressed: stop,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Text(
                  done ? 'Finish' : 'Stop',
                  style: AE.body(15, w: FontWeight.w800, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayBubble extends StatelessWidget {
  final DayState s;
  final int n;
  const _DayBubble(this.s, this.n);
  @override
  Widget build(BuildContext context) {
    final (Color bg, Widget child) = switch (s) {
      DayState.kept => (AE.green, const Icon(LucideIcons.check, size: 16, color: Colors.white)),
      DayState.broke => (AE.red, const Icon(LucideIcons.x, size: 16, color: Colors.white)),
      DayState.noLog => (
        Colors.white24,
        Text(
          '?',
          style: AE.body(14, w: FontWeight.w800, color: Colors.white),
        ),
      ),
      DayState.today => (
        Colors.white,
        Text(
          '$n',
          style: AE.body(14, w: FontWeight.w900, color: AE.violet),
        ),
      ),
      DayState.future => (
        Colors.white12,
        Text(
          '$n',
          style: AE.body(13, w: FontWeight.w700, color: Colors.white60),
        ),
      ),
    };
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: child,
      ),
    );
  }
}

class _LitoTip extends StatelessWidget {
  final String text;
  const _LitoTip(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 12, 16, 12),
    decoration: BoxDecoration(color: const Color(0xFFE6EDFD), borderRadius: BorderRadius.circular(22)),
    child: Row(
      children: [
        const SizedBox(width: 62, child: Center(child: LitoStill(level: 0, size: 52))),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: AE.body(15.5, w: FontWeight.w600, height: 1.4)),
        ),
      ],
    ),
  );
}

String _tipSubject(String key) => switch (key) {
  'late_dinner' => 'Late dinners are',
  'fried' => 'Fried or fatty meals are',
  'coffee_empty' => 'Coffee on an empty stomach is',
  'short_sleep' => 'Short sleep is',
  'softdrink' => 'Softdrinks are',
  'large_portion' => 'Large portions are',
  'stress' => 'Stressful days are',
  _ => 'This is',
};

String _tipTest(String key) => switch (key) {
  'late_dinner' => 'try an earlier dinner',
  'fried' => 'try grilled or boiled food instead',
  'coffee_empty' => 'try eating before your coffee',
  'short_sleep' => 'try sleeping at least 7 hours',
  'softdrink' => 'try water instead of softdrinks',
  'large_portion' => 'try smaller portions',
  'stress' => 'try a short walk or breathing break on busy days',
  _ => 'try changing it',
};

class _EmptyPatterns extends StatelessWidget {
  const _EmptyPatterns();
  @override
  Widget build(BuildContext context) => const _LitoTip(
    'Keep logging for a week. Once you have a few meals and symptoms, I will show what tends to come before them.',
  );
}
