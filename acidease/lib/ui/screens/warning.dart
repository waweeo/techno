import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../logic/red_flags.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';
import 'shell.dart';

/// Figure 9, left. Shown whenever a warning sign is detected; never shows lifestyle tips.
class WarningScreen extends StatelessWidget {
  final List<RedFlagHit> hits;
  final String original;
  const WarningScreen({super.key, required this.hits, required this.original});

  Future<void> _open(BuildContext context, Uri uri, String fallback) async {
    bool ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(fallback)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              height: top + 430,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE5392F), AE.red, Color(0xFFA81C17)],
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -60,
                    top: -40,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), shape: BoxShape.circle),
                    ),
                  ),
                  const Positioned(right: 4, bottom: 0, child: LitoMood(level: 3, size: 165)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(22, top + 14, 14, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _Pulse(),
                            const SizedBox(width: 12),
                            Text(
                              'Warning sign',
                              style: AE.body(17, w: FontWeight.w800, color: Colors.white),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => Navigator.maybePop(context),
                              style: IconButton.styleFrom(backgroundColor: Colors.white24),
                              icon: const Icon(LucideIcons.x, color: Colors.white, size: 22),
                              tooltip: 'Close',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Reveal(
                          child: Text(
                            'See a doctor\nsoon.',
                            style: AE.display(54, color: Colors.white, height: 1.0, spacing: -1.5),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Reveal(
                          index: 1,
                          child: SizedBox(
                            width: 170,
                            child: Text(
                              warningLead(hits, original),
                              style: AE.body(16.5, color: Colors.white.withValues(alpha: 0.9), height: 1.45),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What worried me', style: AE.body(17, w: FontWeight.w800)),
                  const SizedBox(height: 12),
                  for (final (i, h) in hits.indexed)
                    Reveal(
                      index: i + 2,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AE.red.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AE.red.withValues(alpha: 0.18)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(color: AE.red, borderRadius: BorderRadius.circular(10)),
                              child: const Icon(LucideIcons.triangleAlert, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Text(h.reason, style: AE.body(16.5, w: FontWeight.w600, height: 1.35)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Bouncy(
                    onTap: () => _open(context, Uri.parse('tel:911'), 'Call 911 from your phone dialer.'),
                    pressedScale: 0.96,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AE.ink,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: AE.ink.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(color: AE.red, shape: BoxShape.circle),
                            child: const Icon(LucideIcons.phone, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Chest pain, trouble breathing, or vomiting blood? Call 911 now.',
                              style: AE.body(16, w: FontWeight.w700, color: Colors.white, height: 1.3),
                            ),
                          ),
                          const Icon(LucideIcons.chevronRight, color: Colors.white54, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: PrimaryButton(
                          'Find a clinic',
                          icon: LucideIcons.mapPin,
                          color: AE.red,
                          onTap: () => _open(
                            context,
                            Uri.parse('geo:0,0?q=gastroenterologist'),
                            'Search your maps app for a gastroenterologist near you.',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 5,
                        child: OutlineButtonAE(
                          'Doctor report',
                          onTap: () {
                            shellTab.value = 3;
                            Navigator.of(context).popUntil((r) => r.isFirst);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      "I can't diagnose or prescribe. I can help you get ready.",
                      textAlign: TextAlign.center,
                      style: AE.body(14.5, w: FontWeight.w500, color: AE.muted),
                    ),
                  ),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A white alert badge with a soft ring that keeps pulsing outward.
class _Pulse extends StatefulWidget {
  const _Pulse();
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 40,
    height: 40,
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 30 + 14 * _c.value,
            height: 30 + 14 * _c.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.35 * (1 - _c.value)),
            ),
          ),
          child!,
        ],
      ),
      child: Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: const Icon(LucideIcons.triangleAlert, color: AE.red, size: 16),
      ),
    ),
  );
}
