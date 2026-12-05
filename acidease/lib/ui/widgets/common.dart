import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import 'log_parts.dart';
import 'playful.dart';

/// Row of brand colors (logo indicator strip).
class IndicatorStrip extends StatelessWidget {
  final List<Color> colors;
  final double width, height;
  const IndicatorStrip({super.key, this.colors = AE.strip, this.width = 84, this.height = 4});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final c in colors) Expanded(child: ColoredBox(color: c))],
    ),
  );
}

/// Images cut from the mockups. Light-background images were whitened (background = pure white), so they are
/// multiplied by the [surface] color they sit on; that makes the background disappear into any light surface.
class AeImage extends StatelessWidget {
  final String name;
  final double? width, height;
  final Color? surface;
  final Alignment alignment;
  final BoxFit fit;

  /// Fades the picture out toward its edges so its square box melts into whatever is behind it.
  final bool soft;
  const AeImage(
    this.name, {
    super.key,
    this.width,
    this.height,
    this.surface,
    this.alignment = Alignment.center,
    this.fit = BoxFit.contain,
    this.soft = false,
  });
  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      "assets/img/$name.png",
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      filterQuality: FilterQuality.medium,
      color: surface,
      colorBlendMode: surface == null ? null : BlendMode.multiply,
    );
    if (!soft) return img;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const RadialGradient(
        radius: 0.72,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0, 0.72, 1],
      ).createShader(r),
      child: img,
    );
  }
}

/// Main action button: squishes when pressed and casts a soft shadow in its color. Inside a log screen it takes
/// that screen's color unless [color] is given.
class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? color;
  final double height;
  const PrimaryButton(this.label, {super.key, this.icon, this.onTap, this.color, this.height = 56});
  @override
  Widget build(BuildContext context) {
    final c = color ?? LogAccent.maybeOf(context) ?? AE.ink;
    final on = onTap != null;
    return Bouncy(
      squish: on,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: on
              ? [BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 7))]
              : null,
        ),
        child: FilledButton(
          onPressed: onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          style: FilledButton.styleFrom(
            backgroundColor: c,
            disabledBackgroundColor: const Color(0xFFD9DDE3),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: on ? Colors.white : AE.faint),
                const SizedBox(width: 12),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AE.body(18.5, w: FontWeight.w800, color: on ? Colors.white : AE.faint),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OutlineButtonAE extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final double height;
  const OutlineButtonAE(this.label, {super.key, this.icon, this.onTap, this.color = AE.ink, this.height = 56});
  @override
  Widget build(BuildContext context) => Bouncy(
    squish: onTap != null,
    pressedScale: 0.96,
    child: SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: color.withValues(alpha: 0.05),
          side: BorderSide(color: color, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 20, color: color), const SizedBox(width: 12)],
            Flexible(
              child: Text(
                label,
                style: AE.body(18.5, w: FontWeight.w800, color: color),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Pill switch with a round knob that springs across.
class AeToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color color;
  const AeToggle({super.key, required this.value, this.onChanged, this.color = AE.ink});
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    child: GestureDetector(
      onTap: onChanged == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onChanged!(!value);
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 52,
        height: 31,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? color : const Color(0xFFD5D9E0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 4, offset: const Offset(0, 1)),
              ],
            ),
            child: value ? Icon(Icons.check_rounded, size: 15, color: color) : null,
          ),
        ),
      ),
    ),
  );
}

class NavItem {
  final IconData icon;
  final String label;
  const NavItem(this.icon, this.label);
}

const navItems = [
  NavItem(LucideIcons.house, 'Today'),
  NavItem(LucideIcons.chartNoAxesColumn, 'Patterns'),
  NavItem(LucideIcons.messageSquare, 'Ask'),
  NavItem(LucideIcons.fileText, 'Report'),
  NavItem(LucideIcons.user, 'Me'),
];

/// Floating frosted-glass tab bar. It sits inset above the gesture bar; the Shell uses `extendBody`, so the screens
/// scroll behind it and show through the blur. The active tab gets a soft ink pill, bold ink text and the brand strip.
class BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const BottomNav({super.key, required this.index, required this.onTap});

  static const double barHeight = 66;
  static const double radius = 24;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: DecoratedBox(
        key: const ValueKey('floating-nav'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(color: AE.ink.withValues(alpha: 0.12), blurRadius: 28, offset: const Offset(0, 10)),
            BoxShadow(color: AE.ink.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 1)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              key: const ValueKey('nav-glass'),
              height: barHeight,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < navItems.length; i++)
                    Expanded(
                      child: _NavButton(item: navItems[i], active: i == index, onTap: () => onTap(i)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _NavButton extends StatelessWidget {
  final NavItem item;
  final bool active;
  final VoidCallback onTap;
  const _NavButton({required this.item, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    label: item.label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: active ? AE.ink.withValues(alpha: 0.07) : Colors.transparent,
          borderRadius: BorderRadius.circular(BottomNav.radius - 6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: 22, color: active ? AE.ink : AE.faint),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: AE.body(12.5, w: active ? FontWeight.w800 : FontWeight.w500, color: active ? AE.ink : AE.faint),
            ),
            const SizedBox(height: 3),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: active ? 1 : 0,
              child: const IndicatorStrip(colors: AE.strip5, width: 20, height: 2.5),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Small rounded color square used as a bullet.
class ColorSquare extends StatelessWidget {
  final Color color;
  final double size;
  const ColorSquare(this.color, {super.key, this.size = 13});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
  );
}

String clock12(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

String minutesTo12(int minutes) => clock12(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));
