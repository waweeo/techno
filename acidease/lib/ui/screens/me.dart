import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../logic/storage.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';

const _lockLines = [
  'Everything you log stays on this phone.',
  'No account, no cloud, no ads. Just us.',
  'I work with no internet at all.',
  'Delete all your data anytime, below.',
];

/// Me: who you are, privacy, the dinner reminder and true storage figures (spec §11).
class MeScreen extends StatefulWidget {
  const MeScreen({super.key});
  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  StorageSizes? _sizes;
  int _seenEntries = -1;
  String? _bubble;
  int _taps = 0;
  Timer? _bubbleTimer;

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final app = context.read<AppState>();
    final s = await readStorage(await app.repo.sizeBytes());
    if (mounted) setState(() => _sizes = s);
  }

  void _tapLito() {
    _bubbleTimer?.cancel();
    setState(() => _bubble = _lockLines[_taps++ % _lockLines.length]);
    _bubbleTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _bubble = null);
    });
  }

  Future<void> _editName() async {
    final app = context.read<AppState>();
    final ctrl = TextEditingController(text: app.settings.name);
    final name = await showAeSheet<String>(
      context,
      (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What should Lito call you?', style: AE.display(26)),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              style: AE.body(18, w: FontWeight.w700),
              onSubmitted: (v) => Navigator.pop(c, v),
              decoration: InputDecoration(
                filled: true,
                fillColor: AE.tile,
                hintText: 'Your name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton('Save', onTap: () => Navigator.pop(c, ctrl.text)),
            ),
          ],
        ),
      ),
    );
    if (name != null) await app.updateSettings(app.settings.copyWith(name: name.trim()));
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete all your data?', style: AE.display(24)),
        content: Text(
          'This removes every meal, symptom, chat and setting from this phone. It cannot be undone.',
          style: AE.body(16, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AE.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await context.read<AppState>().wipeAll();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    if (_seenEntries != app.entries.length + app.chat.length) {
      _seenEntries = app.entries.length + app.chat.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // white status bar text over the cobalt header
      child: Scaffold(
        backgroundColor: Colors.white,
        body: ListView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 12),
          children: [
            // ---- Header ----
            Container(
              height: top + 290,
              clipBehavior: Clip.antiAlias,
              // Solid cobalt so the Lito-with-lock picture (drawn on cobalt) blends in.
              decoration: const BoxDecoration(
                color: AE.cobalt,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    right: 14,
                    bottom: 0,
                    child: LitoMood(level: 0, size: 140, prop: LitoProp.lock, onTap: _tapLito),
                  ),
                  Positioned(
                    right: 18,
                    top: top + 70,
                    width: 180,
                    child: IgnorePointer(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: ScaleTransition(scale: a, alignment: Alignment.bottomRight, child: c),
                        ),
                        child: _bubble == null
                            ? const SizedBox.shrink()
                            : Container(
                                key: ValueKey(_bubble),
                                padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(14),
                                    topRight: Radius.circular(14),
                                    bottomLeft: Radius.circular(14),
                                    bottomRight: Radius.circular(4),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AE.ink.withValues(alpha: 0.2),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Text(_bubble!, style: AE.body(14, w: FontWeight.w600, height: 1.3)),
                              ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, top + 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Bouncy(
                          key: const ValueKey('edit-name'),
                          onTap: _editName,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  s.name.isEmpty ? 'Hi there' : 'Hi, ${s.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AE.display(30, color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                                child: const Icon(LucideIcons.pencil, size: 15, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Pill('Ready', icon: LucideIcons.shieldCheck, color: AE.green, bg: Colors.white),
                        const SizedBox(height: 12),
                        Text(
                          'Lito lives\non this phone.',
                          style: AE.display(38, color: Colors.white, height: 1.0, spacing: -1.2),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: 190,
                          child: Text(
                            'Tap Lito to hear how your data stays private.',
                            style: AE.body(14.5, color: Colors.white.withValues(alpha: 0.85), height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // ---- Settings ----
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Privacy'),
                  Reveal(
                    child: _SettingTile(
                      icon: LucideIcons.wifiOff,
                      color: AE.green,
                      title: 'Work offline',
                      subtitle: 'Runs with no internet',
                      value: true,
                      onChanged: (_) => _note('AcidEase always works offline. There is nothing to turn on.'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Reveal(
                    index: 1,
                    child: _SettingTile(
                      icon: LucideIcons.cloudOff,
                      color: AE.violet,
                      title: 'Send data to the cloud',
                      subtitle: 'Never used for answers',
                      value: false,
                      onChanged: (_) => _note('AcidEase has no cloud. Nothing is ever sent.'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle('Reminder'),
                  Reveal(
                    index: 2,
                    child: _SettingTile(
                      icon: LucideIcons.bell,
                      color: AE.orange,
                      title: 'Dinner reminder',
                      subtitle: 'Every day at ${minutesTo12(s.dinnerMinutes)} · tap to change',
                      value: s.reminderOn,
                      onTap: () => pickDinnerTime(context),
                      onChanged: (v) => app.updateSettings(s.copyWith(reminderOn: v)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle('Space used'),
                  Reveal(index: 3, child: _StorageCard(_sizes)),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: OutlineButtonAE(
                      'Delete all my data',
                      icon: LucideIcons.trash2,
                      color: AE.red,
                      onTap: _delete,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _note(String text) {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap;
  const _SettingTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Bouncy(
    pressedScale: 0.97,
    onTap: onTap ?? () => onChanged(!value),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      decoration: BoxDecoration(color: AE.tile, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AE.body(17, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(subtitle, style: AE.body(14.5, color: AE.muted)),
              ],
            ),
          ),
          Transform.scale(
            scale: 1.1,
            child: AeToggle(
              value: value,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                onChanged(v);
              },
            ),
          ),
        ],
      ),
    ),
  );
}

/// Storage as a donut: the app itself and your log.
class _StorageCard extends StatelessWidget {
  final StorageSizes? s;
  const _StorageCard(this.s);

  @override
  Widget build(BuildContext context) {
    final total = (s?.total ?? 0).toDouble();
    // The log is tiny next to the app; keep it visible as a sliver.
    final logShare = total == 0 ? 0.0 : (s!.log / total).clamp(0.03, 1.0);
    final filesShare = total == 0 ? 0.0 : s!.files / total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AE.tile, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          SizedBox(
            key: const ValueKey('storage-ring'),
            width: 118,
            height: 118,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: s == null ? 0 : 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => CustomPaint(
                painter: _DonutPainter(v, logShare, filesShare),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(s == null ? '…' : formatBytes(s!.total), style: AE.display(19)),
                      Text(
                        'total',
                        style: AE.body(12.5, w: FontWeight.w700, color: AE.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LegendRow(AE.cobalt, 'App', s == null ? '…' : formatBytes(s!.app)),
                const SizedBox(height: 8),
                _LegendRow(AE.lightBlue, 'App files', s == null ? '…' : formatBytes(s!.files)),
                const SizedBox(height: 8),
                _LegendRow(AE.yellow, 'Your log', s == null ? '…' : formatBytes(s!.log)),
                const SizedBox(height: 10),
                Text(
                  'All on this phone.',
                  style: AE.body(13.5, w: FontWeight.w600, color: AE.faint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label, value;
  const _LegendRow(this.color, this.label, this.value);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(label, style: AE.body(15, w: FontWeight.w700)),
      ),
      Text(
        value,
        style: AE.body(15, w: FontWeight.w800, color: AE.muted),
      ),
    ],
  );
}

class _DonutPainter extends CustomPainter {
  final double v, logShare, filesShare;
  _DonutPainter(this.v, this.logShare, this.filesShare);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = AE.track);
    if (v <= 0) return;
    const gap = 0.12;
    final full = math.pi * 2 * v;
    final logSweep = full * logShare;
    final hasFiles = filesShare > 0.005;
    final filesSweep = hasFiles ? full * filesShare : 0.0;
    final appSweep = full - logSweep - filesSweep - gap * (hasFiles ? 3 : 2);
    const start = -math.pi / 2;
    if (appSweep > 0) canvas.drawArc(r, start, appSweep, false, p..color = AE.cobalt);
    if (hasFiles) canvas.drawArc(r, start + appSweep + gap, filesSweep, false, p..color = AE.lightBlue);
    canvas.drawArc(r, start + full - logSweep - gap, math.max(0.01, logSweep), false, p..color = AE.yellow);
  }

  @override
  bool shouldRepaint(_DonutPainter o) => o.v != v || o.logShare != logShare || o.filesShare != filesShare;
}
