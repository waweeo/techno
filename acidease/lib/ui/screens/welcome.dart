import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';
import 'name_screen.dart';

/// Figure 7, left, in the playful style: a cobalt hero where Lito floats, lines that rise in one by one.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final w = MediaQuery.sizeOf(context).width;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    // Flat cobalt over the lower half, where Lito's picture (on a cobalt backdrop) sits.
                    colors: [Color(0xFF3F72F2), AE.cobalt, AE.cobalt],
                    stops: [0, 0.5, 1],
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                ),
                child: Stack(
                  children: [
                    const Positioned(right: -70, top: -50, child: _Bubble(230, 0.08)),
                    Positioned(right: w * 0.36, top: top + 150, child: const _Bubble(18, 0.25)),
                    Positioned(right: 22, top: top + 260, child: const _Bubble(10, 0.3)),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: LitoMood(level: 0, size: w * 0.44, pose: LitoPose.wave),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(28, top + 30, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Reveal(
                            child: Row(
                              children: [
                                Text('AcidEase', style: AE.display(29, color: Colors.white, spacing: -0.6)),
                                const SizedBox(width: 10),
                                const Pill(
                                  'on-device',
                                  color: Colors.white,
                                  bg: Color(0x2EFFFFFF),
                                  icon: LucideIcons.shieldCheck,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const IndicatorStrip(
                            width: 84,
                            height: 4,
                            colors: [AE.red, AE.orange, AE.yellow, AE.green, AE.teal, AE.lightBlue, AE.violet],
                          ),
                          const SizedBox(height: 36),
                          Reveal(
                            index: 1,
                            child: Text(
                              'Find what\nsets off your\nreflux.',
                              style: AE.display(54, color: Colors.white, height: 0.98, spacing: -1.6),
                            ),
                          ),
                          const SizedBox(height: 32),
                          Reveal(
                            index: 2,
                            child: Text(
                              'A pocket companion that runs\non your phone, not in the cloud.',
                              style: AE.body(
                                17,
                                color: Colors.white.withValues(alpha: 0.82),
                                w: FontWeight.w500,
                                height: 1.35,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Reveal(index: 3, child: _Bullet(AE.orange, LucideIcons.utensils, 'Log a meal in two taps')),
                  const Reveal(
                    index: 4,
                    child: _Bullet(AE.cobalt, LucideIcons.messageCircle, 'Ask about any symptom, even offline'),
                  ),
                  const Reveal(
                    index: 5,
                    child: _Bullet(AE.green, LucideIcons.fileText, 'Take a one-page summary to your doctor'),
                  ),
                  const SizedBox(height: 12),
                  Reveal(
                    index: 6,
                    child: SizedBox(
                      width: double.infinity,
                      child: PrimaryButton(
                        'Get started',
                        icon: LucideIcons.arrowRight,
                        color: AE.cobalt,
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NameScreen())),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.lock, size: 15, color: AE.muted),
                      const SizedBox(width: 8),
                      Text('Your data stays on this phone', style: AE.body(15, color: AE.muted)),
                    ],
                  ),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double size, alpha;
  const _Bubble(this.size, this.alpha);
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: alpha),
      shape: BoxShape.circle,
    ),
  );
}

class _Bullet extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;
  const _Bullet(this.color, this.icon, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(text, style: AE.body(17, w: FontWeight.w700)),
        ),
      ],
    ),
  );
}
