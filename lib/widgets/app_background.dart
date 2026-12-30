import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The screen backdrop every glass lens refracts:
/// dark  — radial(#1B2A5E 12% 8%) + radial(#3A1F5E 88% 22%) +
///         radial(#12224A 50% 100%) over #08090E
/// light — radial(#C9D6FF 12% 8%) + radial(#E4D4FF 88% 22%) +
///         radial(#CFE0FF 50% 100%) over #EDEFF5
///
/// Painted once behind everything. Without this colour field the glass has
/// nothing to bend and reads as flat white panels.
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const AppBackdrop(),
        // Fill the whole Scaffold body (including the system nav-bar area
        // when `extendBody` is true), not just the SafeArea child.
        child,
      ],
    );
  }
}

/// The backdrop alone — used as `GlassScaffold.background` so every glass
/// lens on the page refracts this colour field.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    // The backdrop must be its own repaint layer: if it wraps the page as a
    // CustomPaint child, every scroll frame repaints the three radial
    // gradient shaders with it. As a sibling layer it paints once.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(t),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final GlassTokens t;
  _BackdropPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = t.bg0);
    final radius = math.max(size.width, size.height) * 0.72;
    _glow(canvas, size, Offset(size.width * 0.12, size.height * 0.08), radius, t.glowA);
    _glow(canvas, size, Offset(size.width * 0.88, size.height * 0.22), radius, t.glowB);
    _glow(canvas, size, Offset(size.width * 0.50, size.height), radius, t.glowC);
  }

  void _glow(Canvas canvas, Size size, Offset center, double radius, Color color) {
    final alpha = t.isDark ? 0.26 : 0.92;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(
            (center.dx / size.width) * 2 - 1,
            (center.dy / size.height) * 2 - 1,
          ),
          radius: radius / math.min(size.width, size.height),
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 1],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.t != t;
}
