import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';

/// High-performance Liquid Glass surface.
///
/// By default ([useBackdropBlur] = `false`), renders a deeply translucent
/// frosted gradient with a pronounced specular rim highlight and soft shadow —
/// zero offscreen `saveLayer` blur passes, keeping scrolling locked at
/// 60/120fps while letting the [AmbientCloudBackground] glow right through.
///
/// Set [useBackdropBlur] = `true` on floating chrome overlays (such as
/// [FloatingGlassNavBar]) that sit above scrolling content.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.blurSigma = 24.0,
    this.tintColor,
    this.useBackdropBlur = false,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;
  final Color? tintColor;
  final bool useBackdropBlur;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? GlassTokens.cardBorderRadius;

    final Gradient? fillGradient = tintColor == null
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    Colors.white.withValues(alpha: useBackdropBlur ? 0.18 : 0.14),
                    Colors.white.withValues(alpha: useBackdropBlur ? 0.08 : 0.06),
                    Colors.white.withValues(alpha: useBackdropBlur ? 0.11 : 0.08),
                  ]
                : [
                    Colors.white.withValues(alpha: useBackdropBlur ? 0.56 : 0.62),
                    Colors.white.withValues(alpha: useBackdropBlur ? 0.34 : 0.42),
                    Colors.white.withValues(alpha: useBackdropBlur ? 0.44 : 0.50),
                  ],
            stops: const [0.0, 0.55, 1.0],
          )
        : null;

    final Color? solidFill = tintColor;

    final borderColor = isDark
        ? Colors.white.withValues(alpha: useBackdropBlur ? 0.32 : 0.22)
        : Colors.white.withValues(alpha: useBackdropBlur ? 0.96 : 0.92);

    final borderWidth = useBackdropBlur ? 1.35 : 1.15;

    final shadowColor = isDark
        ? Colors.black.withValues(alpha: useBackdropBlur ? 0.50 : 0.30)
        : const Color(0xFF0A2418).withValues(alpha: useBackdropBlur ? 0.12 : 0.07);

    final surfaceDecoration = BoxDecoration(
      color: solidFill,
      gradient: fillGradient,
      borderRadius: radius,
      border: Border.all(color: borderColor, width: borderWidth),
    );

    if (!useBackdropBlur) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Container(
          padding: padding,
          decoration: surfaceDecoration,
          child: child,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: surfaceDecoration,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Consistent circular icon badge used across all medicine cards and headers.
class GlassIconBadge extends StatelessWidget {
  const GlassIconBadge({
    super.key,
    required this.icon,
    this.size = 42,
    this.iconSize = 21,
    this.color,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = color ?? LiquidGlassTheme.readableAccent(context);
    final bgBase = color ?? LiquidGlassTheme.accent;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgBase.withValues(alpha: isDark ? 0.18 : 0.20),
        border: Border.all(
          color: bgBase.withValues(alpha: isDark ? 0.34 : 0.36),
          width: 1.1,
        ),
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}
