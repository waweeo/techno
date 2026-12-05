import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models.dart';
import '../../logic/insights.dart';
import '../../logic/lito_mood.dart';
import '../../logic/reading.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';
import 'log_meal.dart';
import 'log_other.dart';

/// Today: Lito's reading header, the dinner countdown, big log tiles and a swipeable timeline.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  static const _numbers = ['No', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final now = app.now;
    final level = todayLevel(app.entries, now);
    final symptoms = todaySymptoms(app.entries, now);
    final greet = now.hour < 12 ? 'Good morning' : (now.hour < 18 ? 'Good afternoon' : 'Good evening');
    final name = app.settings.name;

    String sub;
    if (symptoms.isEmpty) {
      sub = 'No symptoms so far.\nLog anything you notice.';
    } else {
      final last = symptoms.last;
      final n = symptoms.length < _numbers.length ? _numbers[symptoms.length] : '${symptoms.length}';
      sub =
          '$n symptom${symptoms.length == 1 ? '' : 's'} so far:\n'
          '${symptoms.length == 1 ? '' : 'latest '}${last.label.toLowerCase()} at ${clock12(last.at)}.';
    }

    final today = entriesOn(app.entries, now);
    final streak = loggingStreak(app.entries, now);
    final newest = app.entries.isEmpty ? null : app.entries.reduce((a, b) => (a.id ?? 0) >= (b.id ?? 0) ? a : b);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: level >= 3 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Material(
        color: Colors.white,
        child: ListView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 12),
          children: [
            _Header(
              level: level,
              greeting: name.isEmpty ? greet : '$greet, $name',
              sub: sub,
              dinnerBy: minutesTo12(app.settings.dinnerMinutes),
              logCount: app.entries.length,
              lastKind: newest?.kind,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Reveal(
                    child: Pill(
                      streak == 0 ? 'Start a streak today' : '$streak-day streak',
                      icon: LucideIcons.flame,
                      color: const Color(0xFFB4540A),
                      bg: const Color(0xFFFFEBD6),
                    ),
                  ),
                  Reveal(
                    index: 1,
                    child: Pill(
                      '${today.length} logged today',
                      icon: LucideIcons.listChecks,
                      color: AE.cobalt,
                      bg: const Color(0xFFE6EDFD),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Reveal(
                index: 2,
                child: _DinnerCard(dinner: app.settings.dinnerMinutes, bed: app.settings.bedtimeMinutes, now: now),
              ),
            ),
            const Padding(padding: EdgeInsets.fromLTRB(20, 24, 20, 0), child: SectionTitle('Log something')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  for (final (i, t) in _tiles.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Reveal(
                        index: 3 + i,
                        child: _QuickTile(
                          tile: t,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => t.screen())),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
              child: SectionTitle(
                'Your day',
                trailing: today.isEmpty
                    ? null
                    : Text(
                        'Swipe left to delete',
                        style: AE.body(13.5, w: FontWeight.w600, color: AE.faint),
                      ),
              ),
            ),
            if (today.isEmpty)
              const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: _EmptyDay())
            else
              for (var i = 0; i < today.length; i++)
                KeyedSubtree(
                  key: ValueKey('timeline-$i'),
                  child: Reveal(
                    index: 7 + i,
                    child: _TimelineRow(entry: today[i], first: i == 0, last: i == today.length - 1),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _Tile {
  final String label;
  final IconData icon;
  final Color color;
  final Widget Function() screen;
  const _Tile(this.label, this.icon, this.color, this.screen);
}

final _tiles = [
  _Tile('Meal', LucideIcons.utensils, AE.orange, () => const LogMealScreen()),
  _Tile('Symptom', LucideIcons.flame, AE.red, () => const LogSymptomScreen()),
  _Tile('Sleep', LucideIcons.moon, AE.violet, () => const LogSleepScreen()),
  _Tile('Stress', LucideIcons.zap, AE.teal, () => const LogStressScreen()),
];

/// What Lito says right after something new is logged (when the reading did not change).
String _cheer(EntryKind? kind) => switch (kind) {
  EntryKind.meal => 'Yum, logged! I will watch what comes after it.',
  EntryKind.symptom => 'Got it. Thanks for telling me.',
  EntryKind.sleep => 'Sleep logged. Rest really helps.',
  EntryKind.stress => 'Noted. Stress counts too.',
  null => 'Logged!',
};

/// Today's colored header. Lito (drawn in code) wears the face of the reading; tap him for a tip, tap a level on the
/// bar to see that face and what the level means. Previews never change the reading itself.
class _Header extends StatefulWidget {
  final int level;
  final String greeting, sub, dinnerBy;
  final int logCount;
  final EntryKind? lastKind;
  const _Header({
    required this.level,
    required this.greeting,
    required this.sub,
    required this.dinnerBy,
    required this.logCount,
    required this.lastKind,
  });
  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  int? _preview;
  String? _bubble;
  int _taps = 0;
  Timer? _previewTimer, _bubbleTimer;

  int get _shown => _preview ?? widget.level;

  @override
  void didUpdateWidget(_Header old) {
    super.didUpdateWidget(old);
    if (old.level != widget.level) {
      // The reading changed (something was logged): Lito reacts and comments.
      _taps = 0;
      _say(litoLine(widget.level, 0, dinnerBy: widget.dinnerBy));
    } else if (widget.logCount > old.logCount) {
      // Something new was logged but the reading stayed the same: a quick thank-you.
      _say(_cheer(widget.lastKind), for_: const Duration(seconds: 3));
    }
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _bubbleTimer?.cancel();
    super.dispose();
  }

  void _say(String text, {Duration for_ = const Duration(seconds: 5)}) {
    _bubbleTimer?.cancel();
    setState(() => _bubble = text);
    _bubbleTimer = Timer(for_, () {
      if (mounted) setState(() => _bubble = null);
    });
  }

  void _tapLito() {
    _say(litoLine(_shown, _taps, dinnerBy: widget.dinnerBy));
    _taps++;
  }

  void _pick(int level) {
    HapticFeedback.selectionClick();
    _previewTimer?.cancel();
    setState(() => _preview = level == widget.level ? null : level);
    _say(levelMeaning(level), for_: const Duration(seconds: 3));
    _previewTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _preview = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    final onBg = level >= 3 ? Colors.white : AE.ink;
    final width = MediaQuery.sizeOf(context).width;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: AE.levels[level],
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      padding: EdgeInsets.fromLTRB(25, MediaQuery.paddingOf(context).top + 18, 25, 28),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -26,
            top: 16,
            child: LitoMood(level: _shown, size: 178, onTap: _tapLito),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AE.body(17.5, w: FontWeight.w600, color: onBg),
              ),
              const SizedBox(height: 30),
              Text(
                "Today's reading",
                style: AE.body(15, w: FontWeight.w700, color: onBg.withValues(alpha: 0.72)),
              ),
              const SizedBox(height: 2),
              // Long level words (Medium, Strong, Severe) scale down so they never run into Lito.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * 0.56),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                        child: c,
                      ),
                    ),
                    child: Text(
                      levelName(level),
                      key: ValueKey(level),
                      style: AE.display(86, color: onBg, height: 1.02, spacing: -2.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 220,
                child: Text(
                  widget.sub,
                  style: AE.body(17, w: FontWeight.w500, color: onBg, height: 1.3),
                ),
              ),
              const SizedBox(height: 6),
              _LevelBar(level: level, preview: _preview, onBg: onBg, onPick: _pick),
            ],
          ),
          // Speech bubble above Lito.
          Positioned(
            right: 0,
            top: -8,
            width: math.min(200, width * 0.52),
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(a),
                    alignment: Alignment.bottomRight,
                    child: c,
                  ),
                ),
                child: _bubble == null
                    ? const SizedBox.shrink()
                    : _SpeechBubble(key: const ValueKey('lito-bubble'), text: _bubble!),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  final String text;
  const _SpeechBubble({super.key, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(14),
        topRight: Radius.circular(14),
        bottomLeft: Radius.circular(14),
        bottomRight: Radius.circular(4),
      ),
      boxShadow: [BoxShadow(color: AE.ink.withValues(alpha: 0.18), blurRadius: 14, offset: const Offset(0, 4))],
    ),
    child: Text(text, style: AE.body(14, w: FontWeight.w600, height: 1.3)),
  );
}

/// Calm → Severe strip with a triangle over today's level.
class _LevelBar extends StatelessWidget {
  final int level;
  final int? preview;
  final Color onBg;
  final ValueChanged<int> onPick;
  const _LevelBar({required this.level, required this.preview, required this.onBg, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final seg = c.maxWidth / 5;
        double markerLeft(int l) => seg * l + seg / 2 - 8;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => onPick((d.localPosition.dx / seg).floor().clamp(0, 4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 11,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Today's reading: solid marker, slides when the reading changes.
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutBack,
                      left: markerLeft(level),
                      top: 0,
                      child: CustomPaint(size: const Size(16, 11), painter: _TrianglePainter(onBg)),
                    ),
                    // A level being previewed: outlined marker.
                    if (preview != null)
                      Positioned(
                        left: markerLeft(preview!),
                        top: 0,
                        child: CustomPaint(size: const Size(16, 11), painter: _TrianglePainter(onBg, outline: true)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 14,
                decoration: BoxDecoration(
                  border: Border.all(color: AE.ink, width: 2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 5; i++) ...[
                        if (i > 0) Container(width: 2, color: AE.ink),
                        Expanded(child: ColoredBox(color: AE.levels[i])),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      child: Text(
                        AE.levelNames[i],
                        textAlign: i == 0 ? TextAlign.left : (i == 4 ? TextAlign.right : TextAlign.center),
                        style: AE
                            .body(14, w: i == (preview ?? level) ? FontWeight.w900 : FontWeight.w700, color: onBg)
                            .copyWith(
                              decoration: i == preview ? TextDecoration.underline : null,
                              decorationColor: onBg,
                              decorationThickness: 2,
                            ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  final bool outline;
  _TrianglePainter(this.color, {this.outline = false});
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width / 2, s.height)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = outline ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color || old.outline != outline;
}

/// "Finish dinner by" with a ring that empties as dinner time gets closer. Tap to change the time.
class _DinnerCard extends StatelessWidget {
  final int dinner, bed;
  final DateTime now;
  const _DinnerCard({required this.dinner, required this.bed, required this.now});

  @override
  Widget build(BuildContext context) {
    final mins = now.hour * 60 + now.minute;
    final left = dinner - mins;
    final String status;
    if (left > 0) {
      status = left >= 60 ? '${left ~/ 60} h ${left % 60} min to go' : '$left min to go';
    } else {
      status = 'Kitchen closed. Bed at ${minutesTo12(bed)}.';
    }
    final fill = left <= 0 ? 1.0 : 1 - (left / 360).clamp(0.0, 1.0);
    return Bouncy(
      key: const ValueKey('dinner-card'),
      onTap: () => pickDinnerTime(context),
      pressedScale: 0.97,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF3A6CF0), AE.cobalt, Color(0xFF1B44B0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: AE.cobalt.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Finish dinner by',
                    style: AE.body(15, w: FontWeight.w700, color: Colors.white70),
                  ),
                  const SizedBox(height: 2),
                  Text(minutesTo12(dinner), style: AE.display(40, color: Colors.white, spacing: -1)),
                  const SizedBox(height: 6),
                  Text(
                    status,
                    style: AE.body(15, w: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '2½ h before bed · tap to change',
                    style: AE.body(13, w: FontWeight.w600, color: Colors.white60),
                  ),
                ],
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fill),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => CustomPaint(
                size: const Size(82, 82),
                painter: _RingPainter(v, left <= 0 ? AE.yellow : Colors.white),
                child: SizedBox(
                  width: 82,
                  height: 82,
                  child: Icon(left <= 0 ? LucideIcons.moon : LucideIcons.utensils, color: Colors.white, size: 28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color;
  _RingPainter(this.v, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(5, 5, s.width - 10, s.height - 10);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = Colors.white.withValues(alpha: 0.18));
    if (v > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}

class _QuickTile extends StatelessWidget {
  final _Tile tile;
  final VoidCallback onTap;
  const _QuickTile({required this.tile, required this.onTap});

  @override
  Widget build(BuildContext context) => Bouncy(
    onTap: onTap,
    child: Container(
      height: 104,
      decoration: BoxDecoration(color: tile.color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(22)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: tile.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: tile.color.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Icon(tile.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 9),
          Text(tile.label, style: AE.body(14.5, w: FontWeight.w800)),
        ],
      ),
    ),
  );
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
    decoration: BoxDecoration(color: AE.tile, borderRadius: BorderRadius.circular(22)),
    child: Row(
      children: [
        const SizedBox(width: 64, child: Center(child: LitoStill(level: 0, size: 52))),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Nothing logged yet today. Tap a tile above and your day fills in here.',
            style: AE.body(15.5, w: FontWeight.w600, color: AE.muted, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

/// One entry on the day's timeline. Swipe left to delete, with Undo.
class _TimelineRow extends StatelessWidget {
  final Entry entry;
  final bool first, last;
  const _TimelineRow({required this.entry, required this.first, required this.last});

  Future<void> _delete(BuildContext context) async {
    final app = context.read<AppState>();
    final e = entry;
    final messenger = ScaffoldMessenger.of(context);
    await app.remove(e);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted ${entryLook(e).$3.toLowerCase()}.'),
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => app.add(Entry(kind: e.kind, at: e.at, label: e.label, level: e.level, extra: e.extra)),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final color = entryLook(e).$1;
    return Dismissible(
      key: ObjectKey(e.id ?? e),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _delete(context),
      background: Container(
        margin: const EdgeInsets.fromLTRB(20, 5, 20, 5),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(color: AE.red, borderRadius: BorderRadius.circular(18)),
        child: const Icon(LucideIcons.trash2, color: Colors.white),
      ),
      child: IntrinsicHeight(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 66,
                child: Center(
                  child: Text(
                    clock12(e.at),
                    style: AE.body(14, w: FontWeight.w700, color: AE.muted),
                  ),
                ),
              ),
              SizedBox(
                width: 20,
                child: CustomPaint(
                  painter: _SpinePainter(color, first: first, last: last),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: EntryCard(e)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Timeline spine: a line through the day with a colored dot per entry.
class _SpinePainter extends CustomPainter {
  final Color color;
  final bool first, last;
  _SpinePainter(this.color, {required this.first, required this.last});
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final line = Paint()
      ..color = AE.track
      ..strokeWidth = 3;
    canvas.drawLine(Offset(c.dx, first ? c.dy : 0), Offset(c.dx, last ? c.dy : s.height), line);
    canvas.drawCircle(c, 8, Paint()..color = Colors.white);
    canvas.drawCircle(c, 6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SpinePainter o) => o.color != color || o.first != first || o.last != last;
}
