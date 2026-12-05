import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_state.dart';
import '../../logic/insights.dart';
import '../../logic/red_flags.dart';
import '../../logic/report.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';
import 'warning.dart';

const _page = Color(0xFFF1F3F6);

/// Report: a doctor-ready summary of the last 30 days. Numbers open the days behind them; warning signs can be
/// answered right here.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool _busy = false;

  Future<File> _writePdf(ReportData r, String name) async {
    final bytes = await reportPdf(r, name);
    final dir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final f = File(p.join(dir.path, 'AcidEase-report-${DateFormat('yyyy-MM-dd').format(r.made)}.pdf'));
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }

  Future<void> _save(ReportData r, String name) async {
    setState(() => _busy = true);
    try {
      final f = await _writePdf(r, name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved ${p.basename(f.path)} on this phone.'),
          persist: false, // snackbars with an action stay forever by default; this one should fade like the rest
          action: SnackBarAction(label: 'Share', onPressed: () => _shareFile(f)),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save the PDF: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareFile(File f) => SharePlus.instance.share(
    ShareParams(
      files: [XFile(f.path, mimeType: 'application/pdf')],
      text: 'My reflux summary',
    ),
  );

  Future<void> _share(ReportData r, String name) async {
    setState(() => _busy = true);
    try {
      await _shareFile(await _writePdf(r, name));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not share the PDF: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askFlag(String key) async {
    final app = context.read<AppState>();
    final answer = await showAeSheet<bool>(
      context,
      (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(reportFlagLabels[key]!, style: AE.display(26)),
          const SizedBox(height: 6),
          Text(
            'Have you had this in the last 30 days? Your answer goes on the report for your doctor.',
            style: AE.body(15.5, color: AE.muted, height: 1.4),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlineButtonAE('No, not in 30 days', icon: LucideIcons.check, onTap: () => Navigator.pop(c, false)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              'Yes',
              icon: LucideIcons.triangleAlert,
              color: AE.red,
              onTap: () => Navigator.pop(c, true),
            ),
          ),
        ],
      ),
    );
    if (answer == null || !mounted) return;
    await app.updateSettings(app.settings.copyWith(flagAnswers: {...app.settings.flagAnswers, key: answer}));
    if (answer && mounted) {
      // A warning sign always goes to the warning screen.
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WarningScreen(hits: [redFlagFor(key)], original: ''),
        ),
      );
    }
  }

  void _showDays(String title, List<(DateTime, int)> days, String empty) => showAeSheet<void>(
    context,
    (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AE.display(26)),
        const SizedBox(height: 4),
        Text('Last 30 days, newest first.', style: AE.body(15, color: AE.muted)),
        const SizedBox(height: 12),
        if (days.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(empty, style: AE.body(16, color: AE.muted)),
          )
        else
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final (i, (d, l)) in days.indexed)
                    Reveal(
                      index: i,
                      dy: 10,
                      child: Container(
                        key: const ValueKey('day-row'),
                        margin: const EdgeInsets.only(bottom: 7),
                        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                        decoration: BoxDecoration(color: AE.tile, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(DateFormat('EEE, d MMM').format(d), style: AE.body(16, w: FontWeight.w700)),
                            ),
                            Pill(
                              AE.levelNames[l.clamp(0, 4)],
                              color: l >= 3 ? Colors.white : AE.ink,
                              bg: AE.levels[l.clamp(0, 4)],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final r = buildReport(app.entries, app.settings, app.now);
    final days = reportDays(app.entries, app.now);
    final name = app.settings.name;
    return Scaffold(
      backgroundColor: _page,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(18, 0, 18, 20 + MediaQuery.paddingOf(context).bottom),
          children: [
            SizedBox(
              height: 168,
              child: Stack(
                children: [
                  Positioned(
                    left: 4,
                    top: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Report', style: AE.display(40, spacing: -1.2)),
                        const SizedBox(height: 10),
                        if (name.isNotEmpty) Pill('For $name', icon: LucideIcons.user, bg: Colors.white),
                      ],
                    ),
                  ),
                  const Positioned(
                    right: 14,
                    bottom: -6,
                    child: LitoMood(level: 0, size: 118, prop: LitoProp.clipboard),
                  ),
                ],
              ),
            ),
            Reveal(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(color: AE.ink.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const IndicatorStrip(height: 8, width: double.infinity),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Reflux summary', style: AE.display(28, spacing: -0.8)),
                          const SizedBox(height: 4),
                          Text(
                            'Last 30 days. Made on this phone, ${DateFormat('d MMM y').format(r.made)}.',
                            style: AE.body(14, w: FontWeight.w500, color: AE.muted),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _Stat(
                                key: const ValueKey('stat-heartburn'),
                                value: r.heartburnDays,
                                label: 'days with\nheartburn',
                                color: AE.red,
                                onTap: () => _showDays(
                                  '${r.heartburnDays} days with heartburn',
                                  days.heartburn,
                                  'No heartburn logged in the last 30 days.',
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Stat(
                                key: const ValueKey('stat-nights'),
                                value: r.symptomNights,
                                label: 'nights with\nsymptoms',
                                color: AE.violet,
                                onTap: () => _showDays(
                                  '${r.symptomNights} nights with symptoms',
                                  days.nights,
                                  'No night-time symptoms logged.',
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Stat(
                                key: const ValueKey('stat-antacid'),
                                value: r.antacidDays,
                                label: 'days antacid\nwas used',
                                color: AE.teal,
                                onTap: () => _showDays(
                                  '${r.antacidDays} days with antacid',
                                  days.antacid,
                                  'No antacid logged in the last 30 days.',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap a number to see the days.',
                            textAlign: TextAlign.center,
                            style: AE.body(13, w: FontWeight.w600, color: AE.faint),
                          ),
                          const SizedBox(height: 14),
                          _Row(
                            icon: LucideIcons.chartNoAxesColumn,
                            color: AE.orange,
                            label: 'Strongest pattern',
                            child: r.strongest == null
                                ? Text('Not enough data yet', style: AE.body(15.5, color: AE.muted))
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(r.strongest!.title, style: AE.body(16.5, w: FontWeight.w800)),
                                      Text(
                                        'symptoms after ${r.strongest!.followed} of ${r.strongest!.total} times',
                                        style: AE.body(14.5, color: AE.muted),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 10),
                          _Row(
                            icon: LucideIcons.quote,
                            color: AE.cobalt,
                            label: "In the patient's words",
                            child: Text(
                              r.ownWords ?? 'Nothing written yet',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: r.ownWords == null
                                  ? AE.body(15.5, color: AE.muted)
                                  : AE.body(16.5, w: FontWeight.w800, height: 1.25),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Warning signs asked about',
                                  style: AE.body(15, w: FontWeight.w800, color: AE.muted),
                                ),
                              ),
                              Text(
                                'tap to answer',
                                style: AE.body(13, w: FontWeight.w600, color: AE.faint),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final k in reportFlagLabels.keys)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Bouncy(
                                key: ValueKey('flag-$k'),
                                pressedScale: 0.97,
                                onTap: () => _askFlag(k),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
                                  decoration: BoxDecoration(
                                    color: r.flags[k] == true ? AE.red.withValues(alpha: 0.1) : AE.tile,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(reportFlagLabels[k]!, style: AE.body(15.5, w: FontWeight.w600)),
                                      ),
                                      _FlagMark(r.flags[k]),
                                      const SizedBox(width: 4),
                                      const Icon(LucideIcons.chevronRight, size: 18, color: AE.faint),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 13,
                  child: PrimaryButton(
                    'Save as PDF',
                    icon: LucideIcons.fileText,
                    onTap: _busy ? null : () => _save(r, name),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 10,
                  child: OutlineButtonAE('Share', icon: LucideIcons.share, onTap: _busy ? null : () => _share(r, name)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int value;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Stat({super.key, required this.value, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Bouncy(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CountUp(value, style: AE.display(44, color: color, spacing: -1.5, height: 1.05)),
            const SizedBox(height: 6),
            Text(
              label,
              style: AE.body(13, w: FontWeight.w700, color: AE.muted, height: 1.2),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final Widget child;
  const _Row({required this.icon, required this.color, required this.label, required this.child});
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 19, color: color),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AE.body(13.5, w: FontWeight.w700, color: AE.muted),
            ),
            const SizedBox(height: 2),
            child,
          ],
        ),
      ),
    ],
  );
}

class _FlagMark extends StatelessWidget {
  final bool? v;
  const _FlagMark(this.v);
  @override
  Widget build(BuildContext context) {
    if (v == null) {
      return Text(
        'Not asked',
        style: AE.body(14.5, w: FontWeight.w700, color: AE.faint),
      );
    }
    final color = v! ? AE.red : AE.green;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
          child: Icon(v! ? LucideIcons.triangleAlert : LucideIcons.check, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 7),
        Text(flagAnswerText(v), style: AE.body(15.5, w: FontWeight.w800)),
      ],
    );
  }
}
