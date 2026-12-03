import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Shadow for floating glass: a wide soft lift plus a tight contact shadow.
List<BoxShadow> glassShadow([double strength = 1]) => [
      BoxShadow(
        color: Palette.night.withValues(alpha: 0.10 * strength),
        blurRadius: 32,
        spreadRadius: -4,
        offset: const Offset(0, 14),
      ),
      BoxShadow(
        color: Palette.night.withValues(alpha: 0.06 * strength),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];

/// A frosted, light-catching surface.
///
/// [blur] frosts whatever is behind it. It's used on the floating chrome
/// (top bar, sidebar, bottom bar, sign-in card). List items skip the blur:
/// over the soft background they look the same and scroll much faster.
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool blur;
  final Color tint;
  final double opacity;
  final double shadow;

  const Glass({
    super.key,
    required this.child,
    this.radius = Radii.panel,
    this.padding,
    this.blur = false,
    this.tint = Colors.white,
    this.opacity = 0.55,
    this.shadow = 1,
  });

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: shape,
        // Brighter at the top-left, like light falling on curved glass.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint.withValues(alpha: (opacity + 0.2).clamp(0, 1)),
            tint.withValues(alpha: opacity),
            tint.withValues(alpha: (opacity - 0.12).clamp(0, 1)),
          ],
          stops: const [0, 0.45, 1],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: tint == Colors.white ? 0.75 : 0.18), width: 1.2),
      ),
      child: child,
    );
    if (blur) {
      surface = BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: surface);
    }
    return Container(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: shadow > 0 ? glassShadow(shadow) : null),
      child: ClipRRect(borderRadius: shape, child: surface),
    );
  }
}

/// The background behind the whole app: soft pools of club colour on a cool
/// base, so the glass above has something to catch.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) =>
      const RepaintBoundary(child: CustomPaint(painter: _BackgroundPainter(), size: Size.infinite));
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEAF0FA), Color(0xFFDCE6F4)],
        ).createShader(rect),
    );

    void pool(Offset center, double radius, Color color, double alpha) {
      final r = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
          ).createShader(r),
      );
    }

    final w = size.width, h = size.height, s = size.longestSide;
    pool(Offset(w * 0.0, h * 0.10), s * 0.60, Palette.blue, 0.55);
    pool(Offset(w * 1.05, h * 0.45), s * 0.50, Palette.pitch, 0.45);
    pool(Offset(w * 0.10, h * 0.90), s * 0.55, const Color(0xFF6C8FE0), 0.45);
    pool(Offset(w * 0.90, h * 0.0), s * 0.32, Palette.gold, 0.35);
    pool(Offset(w * 0.80, h * 1.02), s * 0.40, Palette.night, 0.22);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A tinted fill used inside glass for highlighted rows and chips.
Color glassTint(Color c, [double alpha = 0.12]) => c.withValues(alpha: alpha);
