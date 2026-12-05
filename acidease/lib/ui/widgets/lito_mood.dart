import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../logic/lito_mood.dart';
import '../theme.dart';

/// Lito drawn in code (Chapter 3 logo style) whose face and motion follow a reading level 0–4.
///
/// - Face morphs smoothly when [level] changes (see [LitoFace]).
/// - Idle motion per level: Calm hops, Mild bobs, Medium sways, Strong shivers, Severe shakes.
/// - Blinks now and then; eyes follow a finger dragged over him.
/// - Tap: squish-and-jump (happy squint at Calm/Mild, a flinch at Strong/Severe), then [onTap].
/// - Respects the system "remove animations" setting: no idle loop, no blinking.
/// How Lito holds his arms.
enum LitoPose {
  /// Arms down at his sides.
  rest,

  /// Right arm up, waving hello.
  wave,
}

/// Something Lito holds in his right hand.
enum LitoProp { none, clipboard, lock }

class LitoMood extends StatefulWidget {
  final int level;
  final double size;
  final VoidCallback? onTap;
  final LitoPose pose;
  final LitoProp prop;
  const LitoMood({
    super.key,
    required this.level,
    this.size = 150,
    this.onTap,
    this.pose = LitoPose.rest,
    this.prop = LitoProp.none,
  });

  /// Height for a given width (room for the hop, sparkles and the shadow).
  static double heightFor(double size) => size * 1.3;

  @override
  State<LitoMood> createState() => _LitoMoodState();
}

class _LitoMoodState extends State<LitoMood> with TickerProviderStateMixin {
  late final AnimationController _morph = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late final AnimationController _idle = AnimationController(vsync: this);
  late final AnimationController _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 170));
  late final AnimationController _react = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  late LitoFace _from = LitoFace.forLevel(widget.level);
  late LitoFace _to = _from;
  Offset _look = Offset.zero;
  Timer? _blinkTimer;
  final _rng = math.Random();
  bool _still = false;

  static const _periods = {
    LitoMotion.hop: 1100,
    LitoMotion.bob: 2600,
    LitoMotion.sway: 3200,
    LitoMotion.shiver: 2000,
    LitoMotion.shake: 1800,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _startIdle();
    _scheduleBlink();
  }

  void _startIdle() {
    if (_still) {
      _idle.stop();
      return;
    }
    _idle.duration = Duration(milliseconds: _periods[LitoFace.motionFor(widget.level)]!);
    _idle.repeat();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    if (_still) return;
    _blinkTimer = Timer(Duration(milliseconds: 2200 + _rng.nextInt(2600)), () async {
      if (!mounted) return;
      await _blink.forward(from: 0);
      if (mounted) await _blink.reverse();
      _scheduleBlink();
    });
  }

  @override
  void didUpdateWidget(LitoMood old) {
    super.didUpdateWidget(old);
    if (old.level != widget.level) {
      _from = LitoFace.lerp(_from, _to, Curves.easeInOut.transform(_morph.value));
      _to = LitoFace.forLevel(widget.level);
      _morph.forward(from: 0);
      _startIdle();
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _morph.dispose();
    _idle.dispose();
    _blink.dispose();
    _react.dispose();
    super.dispose();
  }

  void _tap() {
    HapticFeedback.lightImpact();
    _react.forward(from: 0);
    widget.onTap?.call();
  }

  void _lookAt(Offset local) {
    final c = Offset(widget.size / 2, LitoMood.heightFor(widget.size) * 0.7);
    final d = (local - c) / (widget.size * 0.5);
    setState(() => _look = Offset(d.dx.clamp(-1.0, 1.0), d.dy.clamp(-1.0, 1.0)));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Lito. Tap to hear from Lito.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        onPanDown: (d) => _lookAt(d.localPosition),
        onPanUpdate: (d) => _lookAt(d.localPosition),
        onPanEnd: (_) => setState(() => _look = Offset.zero),
        onPanCancel: () => setState(() => _look = Offset.zero),
        child: AnimatedBuilder(
          animation: Listenable.merge([_morph, _idle, _blink, _react]),
          builder: (context, _) => CustomPaint(
            size: Size(widget.size, LitoMood.heightFor(widget.size)),
            painter: _LitoPainter(
              face: LitoFace.lerp(_from, _to, Curves.easeInOut.transform(_morph.value)),
              motion: LitoFace.motionFor(widget.level),
              t: _still ? 0 : _idle.value,
              blink: _blink.value,
              react: _react.isAnimating ? _react.value : 0,
              happyReact: widget.level <= 1,
              look: _look,
              pose: widget.pose,
              prop: widget.prop,
            ),
          ),
        ),
      ),
    );
  }
}

class _LitoPainter extends CustomPainter {
  final LitoFace face;
  final LitoMotion motion;
  final double t, blink, react;
  final bool happyReact;
  final Offset look;
  final LitoPose pose;
  final LitoProp prop;
  _LitoPainter({
    required this.face,
    required this.motion,
    required this.t,
    required this.blink,
    required this.react,
    required this.happyReact,
    required this.look,
    this.pose = LitoPose.rest,
    this.prop = LitoProp.none,
  });

  static const _ink = AE.ink;
  static const _bodyTop = Color(0xFF4A86F0);
  static const _bodyMid = AE.cobalt;
  static const _bodyLow = Color(0xFF16307F);
  static const _lid = Color(0xFF2A5BD8);
  static const _cheek = Color(0xFFC8608E);
  static const _water = Color(0xFF9FD3FF);
  static const _armColor = Color(0xFF3B73E2);
  static const _footTop = Color(0xFF3F7BE8);
  static const _footLow = Color(0xFF1A3A98);
  static const _handShade = Color(0xFFC9D6EE);

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width * 0.74; // drop width; the drop is 1.41 d tall (Chapter 3 logo proportions)
    final x0 = (size.width - d) / 2;
    final y0 = size.width * 0.14;
    const twoPi = 2 * math.pi;

    // ---- Motion ----
    double dx = 0, dy = 0, rot = 0, squash = 1;
    switch (motion) {
      case LitoMotion.hop:
        final s = math.sin(math.pi * t).abs();
        dy = -s * 0.10 * d;
        squash = 1 - 0.07 * math.pow(1 - s, 6);
      case LitoMotion.bob:
        dy = -math.sin(twoPi * t) * 0.03 * d;
        rot = math.sin(twoPi * t) * 0.03;
      case LitoMotion.sway:
        rot = math.sin(twoPi * t) * 0.07;
        dy = -math.sin(2 * twoPi * t).abs() * 0.01 * d;
      case LitoMotion.shiver:
        dx = math.sin(twoPi * t * 9) * 0.012 * d;
        dy = -math.sin(twoPi * t) * 0.015 * d;
      case LitoMotion.shake:
        final burst = t < 0.35 ? 1.0 : 0.25;
        dx = math.sin(twoPi * t * 7) * 0.022 * d * burst;
        rot = math.sin(twoPi * t * 7) * 0.015 * burst;
        dy = 0.02 * d;
    }
    if (react > 0) {
      if (happyReact) {
        dy -= math.sin(math.pi * react) * 0.16 * d;
        squash *= 1 - 0.12 * math.sin(twoPi * react) * (1 - react);
      } else {
        dx += math.sin(twoPi * react * 3) * 0.03 * d * (1 - react);
        squash *= 1 - 0.06 * math.sin(math.pi * react);
      }
    }

    final groundY = y0 + 1.49 * d;
    // ---- Shadow (shrinks while he is in the air) ----
    final lift = (-dy / (0.16 * d)).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2 + dx, groundY), width: d * (0.8 - 0.25 * lift), height: d * 0.11),
      Paint()..color = Colors.black.withValues(alpha: 0.14 - 0.06 * lift),
    );

    canvas.save();
    // Pivot at the bottom centre of the drop so squash and sway look grounded.
    final pivot = Offset(size.width / 2 + dx, y0 + 1.41 * d + dy);
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(rot);
    canvas.scale(1 + (1 - squash) * 0.6, squash);
    canvas.translate(-pivot.dx, -pivot.dy);
    canvas.translate(dx, dy);

    Offset p(double x, double y) => Offset(x0 + x * d, y0 + y * d);

    // ---- Arm positions (drawn in front of the body, after the feet) ----
    final cheer = happyReact ? math.sin(math.pi * react) : 0.0; // arms fly up when he laughs
    final swing = math.sin(twoPi * t) * 0.02;
    final lShoulder = p(0.05, 0.96), rShoulder = p(0.95, 0.96);
    final lHand = Offset.lerp(p(-0.07, 1.22 + swing), p(-0.15, 0.72), cheer)!;
    final Offset rHand;
    if (prop != LitoProp.none) {
      rHand = p(1.0, 1.17);
    } else if (pose == LitoPose.wave) {
      final a = math.sin(twoPi * t) * 0.35;
      final v = p(1.17, 0.58) - p(0.90, 0.88);
      rHand = p(0.90, 0.88) + Offset(v.dx * math.cos(a) - v.dy * math.sin(a), v.dx * math.sin(a) + v.dy * math.cos(a));
    } else {
      rHand = Offset.lerp(p(1.07, 1.22 - swing), p(1.15, 0.72), cheer)!;
    }

    // ---- Body ----
    final body = Path()
      ..moveTo(p(0.5, 0).dx, p(0.5, 0).dy)
      ..cubicTo(p(0.66, 0.2).dx, p(0.66, 0.2).dy, p(1.0, 0.6).dx, p(1.0, 0.6).dy, p(1.0, 0.913).dx, p(1.0, 0.913).dy)
      ..arcToPoint(p(0, 0.913), radius: Radius.circular(0.5 * d))
      ..cubicTo(p(0, 0.6).dx, p(0, 0.6).dy, p(0.34, 0.2).dx, p(0.34, 0.2).dy, p(0.5, 0).dx, p(0.5, 0).dy)
      ..close();
    final bounds = Rect.fromLTWH(x0, y0, d, 1.41 * d);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.6, -1),
          end: Alignment(0.7, 1),
          colors: [_bodyTop, _bodyMid, _bodyLow],
          stops: [0, 0.45, 1],
        ).createShader(bounds),
    );

    // Faint rim light so he stands out on blue backgrounds (Me, Welcome).
    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.018 * d,
    );

    // Highlight streak (logo detail B).
    final streak = Path()
      ..moveTo(p(0.365, 0.443).dx, p(0.365, 0.443).dy)
      ..quadraticBezierTo(p(0.2, 0.66).dx, p(0.2, 0.66).dy, p(0.194, 0.864).dx, p(0.194, 0.864).dy);
    canvas.drawPath(
      streak,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.055 * d,
    );

    // ---- Feet (two flat ovals he stands on, in front of the body's bottom) ----
    for (final fx in [0.30, 0.70]) {
      final r = Rect.fromCenter(center: p(fx, 1.40), width: 0.36 * d, height: 0.15 * d);
      canvas.drawOval(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_footTop, _footLow],
          ).createShader(r),
      );
      canvas.drawOval(
        Rect.fromCenter(center: p(fx - 0.03, 1.36), width: 0.17 * d, height: 0.035 * d),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
    }

    // ---- Arms, in front of the body's sides like the 3D renders ----
    _arm(canvas, lShoulder, lHand, d);
    _arm(canvas, pose == LitoPose.wave && prop == LitoProp.none ? p(0.90, 0.88) : rShoulder, rHand, d);

    // ---- Eyebrows ----
    if (face.brows > 0) {
      final bp = Paint()
        ..color = _ink.withValues(alpha: (face.brows * 3).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.032 * d;
      final lift = 0.06 * face.brows;
      canvas.drawLine(p(0.26, 0.79 + 0.015 * face.brows), p(0.39, 0.79 - lift), bp);
      canvas.drawLine(p(0.74, 0.79 + 0.015 * face.brows), p(0.61, 0.79 - lift), bp);
    }

    // ---- Eyes ----
    final eyeR = 0.074 * d;
    final happySquint = happyReact && react > 0.05 && react < 0.75;
    for (final cx in [0.33, 0.67]) {
      final c = p(cx, 0.909);
      if (happySquint) {
        // ^ ^ eyes while he laughs.
        final arc = Path()
          ..moveTo(c.dx - eyeR * 0.9, c.dy + eyeR * 0.3)
          ..quadraticBezierTo(c.dx, c.dy - eyeR * 1.1, c.dx + eyeR * 0.9, c.dy + eyeR * 0.3);
        canvas.drawPath(
          arc,
          Paint()
            ..color = _ink
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 0.034 * d,
        );
        continue;
      }
      canvas.drawCircle(c, eyeR, Paint()..color = Colors.white);
      final pupil = c + Offset(0.012 * d + look.dx * 0.022 * d, 0.006 * d + look.dy * 0.018 * d);
      canvas.drawCircle(pupil, 0.046 * d, Paint()..color = _ink);
      canvas.drawCircle(pupil + Offset(0.016 * d, -0.016 * d), 0.014 * d, Paint()..color = Colors.white);
      // Eyelid: lowered by mood, fully closed while blinking.
      final closed = (face.lids * 0.55 + blink).clamp(0.0, 1.0);
      if (closed > 0) {
        canvas.save();
        canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: eyeR + 0.5)));
        canvas.drawRect(
          Rect.fromLTWH(c.dx - eyeR - 1, c.dy - eyeR - 1, 2 * eyeR + 2, (2 * eyeR + 2) * closed),
          Paint()..color = _lid,
        );
        canvas.restore();
      }
    }

    // ---- Cheeks ----
    if (face.cheeks > 0) {
      final cp = Paint()..color = _cheek.withValues(alpha: 0.9 * face.cheeks);
      canvas.drawCircle(p(0.21, 1.068), 0.048 * d, cp);
      canvas.drawCircle(p(0.79, 1.068), 0.048 * d, cp);
    }

    // ---- Mouth ----
    final a = p(0.39, 1.09), b = p(0.61, 1.09);
    final bend = face.smile * 0.085 * d;
    final mid = Offset((a.dx + b.dx) / 2, a.dy + bend);
    if (face.openMouth > 0.01) {
      // Open, laughing mouth: flat top, round bottom.
      final open = Path()
        ..moveTo(a.dx, a.dy - 0.01 * d)
        ..lineTo(b.dx, b.dy - 0.01 * d)
        ..quadraticBezierTo(mid.dx, mid.dy + face.openMouth * 0.07 * d, a.dx, a.dy - 0.01 * d)
        ..close();
      canvas.drawPath(open, Paint()..color = const Color(0xFF5A1A2C).withValues(alpha: face.openMouth.clamp(0.0, 1.0)));
    }
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy + bend, b.dx, b.dy),
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.034 * d,
    );

    // ---- Tears ----
    if (face.tears > 0) {
      final fall = (t * 2) % 1;
      for (final cx in [0.30, 0.70]) {
        final c = p(cx, 0.99 + 0.12 * fall);
        _drop(canvas, c, 0.035 * d, _water.withValues(alpha: face.tears * (1 - fall * 0.7)));
      }
    }

    // ---- What he holds, then the hands on top ----
    switch (prop) {
      case LitoProp.clipboard:
        _clipboard(canvas, p(1.05, 0.97), d);
      case LitoProp.lock:
        _lock(canvas, p(1.10, 1.06), d);
      case LitoProp.none:
        break;
    }
    _hand(canvas, lHand, d);
    _hand(canvas, rHand, d);
    canvas.restore();

    // ---- Sweat drop (outside the squash so it reads clearly) ----
    if (face.sweat > 0) {
      final slide = (t * 1.5) % 1;
      _drop(
        canvas,
        Offset(x0 + 0.95 * d + dx, y0 + (0.42 + 0.08 * slide) * d + dy),
        0.06 * d,
        _water.withValues(alpha: face.sweat * (1 - 0.5 * slide)),
      );
    }

    // ---- Sparkles ----
    if (face.sparkles > 0) {
      const spots = [(-0.12, 0.30, 0.0), (1.10, 0.22, 0.33), (0.92, -0.05, 0.66)];
      for (final (sx, sy, phase) in spots) {
        final tw = 0.5 + 0.5 * math.sin(2 * math.pi * (t + phase));
        _sparkle(
          canvas,
          Offset(x0 + sx * d, y0 + sy * d + dy * 0.4),
          (0.05 + 0.04 * tw) * d,
          const Color(0xFFFFF4C2).withValues(alpha: face.sparkles * (0.5 + 0.5 * tw)),
        );
      }
    }
  }

  /// A short, round-ended arm with a soft highlight along it.
  void _arm(Canvas canvas, Offset from, Offset to, double d) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = _armColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.10 * d,
    );
    final n = (to - from) / (to - from).distance;
    final side = Offset(-n.dy, n.dx) * (0.022 * d);
    canvas.drawLine(
      from + side + n * (0.05 * d),
      to + side - n * (0.06 * d),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.025 * d,
    );
  }

  /// A white ball hand, lit from the top left.
  void _hand(Canvas canvas, Offset c, double d) {
    final r = 0.085 * d;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [Colors.white, Colors.white, _handShade],
          stops: [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  /// A tan clipboard with a white sheet, a green check and two lines, tilted a little.
  void _clipboard(Canvas canvas, Offset c, double d) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(0.12);
    final board = Rect.fromCenter(center: Offset.zero, width: 0.34 * d, height: 0.44 * d);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, Radius.circular(0.035 * d)),
      Paint()..color = const Color(0xFFE2B878),
    );
    final sheet = board.deflate(0.03 * d).translate(0, 0.02 * d);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sheet, Radius.circular(0.015 * d)),
      Paint()..color = const Color(0xFFFFFBF2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, board.top + 0.015 * d), width: 0.13 * d, height: 0.05 * d),
        Radius.circular(0.012 * d),
      ),
      Paint()..color = const Color(0xFF6B7280),
    );
    final check = Path()
      ..moveTo(-0.07 * d, -0.06 * d)
      ..lineTo(-0.02 * d, -0.01 * d)
      ..lineTo(0.08 * d, -0.11 * d);
    canvas.drawPath(
      check,
      Paint()
        ..color = AE.green
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 0.035 * d,
    );
    final line = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.018 * d;
    canvas.drawLine(Offset(-0.09 * d, 0.06 * d), Offset(0.09 * d, 0.06 * d), line);
    canvas.drawLine(Offset(-0.09 * d, 0.11 * d), Offset(0.05 * d, 0.11 * d), line);
    canvas.restore();
  }

  /// A gold padlock with a silver shackle.
  void _lock(Canvas canvas, Offset c, double d) {
    final body = Rect.fromCenter(center: c, width: 0.27 * d, height: 0.23 * d);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(c.dx, body.top), width: 0.17 * d, height: 0.22 * d),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFFB9C2CF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.04 * d,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(0.03 * d)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF2C94C), Color(0xFFD9A62E)],
        ).createShader(body),
    );
    canvas.drawCircle(c + Offset(0, -0.01 * d), 0.028 * d, Paint()..color = AE.ink);
  }

  void _drop(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - 1.6 * r)
      ..quadraticBezierTo(c.dx + 1.1 * r, c.dy - 0.2 * r, c.dx + r, c.dy + 0.2 * r)
      ..arcToPoint(Offset(c.dx - r, c.dy + 0.2 * r), radius: Radius.circular(r))
      ..quadraticBezierTo(c.dx - 1.1 * r, c.dy - 0.2 * r, c.dx, c.dy - 1.6 * r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawCircle(
      c + Offset(-0.35 * r, -0.1 * r),
      0.25 * r,
      Paint()..color = Colors.white.withValues(alpha: color.a * 0.8),
    );
  }

  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LitoPainter o) => true;
}

/// Lito with the face of [level], standing still (no animation): for pickers and small badges.
class LitoStill extends StatelessWidget {
  final int level;
  final double size;
  final LitoPose pose;
  final LitoProp prop;
  const LitoStill({
    super.key,
    required this.level,
    this.size = 40,
    this.pose = LitoPose.rest,
    this.prop = LitoProp.none,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(size, LitoMood.heightFor(size)),
    painter: _LitoPainter(
      face: LitoFace.forLevel(level),
      motion: LitoFace.motionFor(level),
      t: 0,
      blink: 0,
      react: 0,
      happyReact: false,
      look: Offset.zero,
      pose: pose,
      prop: prop,
    ),
  );
}
