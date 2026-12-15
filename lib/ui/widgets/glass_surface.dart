import 'package:flutter/material.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';

/// High-performance frosted glass surface.
///
/// Renders a translucent frosted gradient with a specular rim highlight and
/// soft shadow — zero offscreen `BackdropFilter` framebuffer readbacks, keeping
/// scrolling and page transitions locked at 60/120fps while letting the
/// [AmbientCloudBackground] glow through.
///
/// Set [useBackdropBlur] = `true` (floating chrome style) for stronger frosted
/// density and elevation on floating overlays such as [FloatingGlassNavBar].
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
                ? (useBackdropBlur
                    ? [
                        const Color(0xFF1A2233).withValues(alpha: 0.88),
                        const Color(0xFF101624).withValues(alpha: 0.82),
                        const Color(0xFF161E2E).withValues(alpha: 0.86),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.14),
                        Colors.white.withValues(alpha: 0.06),
                        Colors.white.withValues(alpha: 0.08),
                      ])
                : (useBackdropBlur
                    ? [
                        Colors.white.withValues(alpha: 0.90),
                        const Color(0xFFF3F7FD).withValues(alpha: 0.80),
                        Colors.white.withValues(alpha: 0.86),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.62),
                        Colors.white.withValues(alpha: 0.42),
                        Colors.white.withValues(alpha: 0.50),
                      ]),
            stops: const [0.0, 0.55, 1.0],
          )
        : null;

    final Color? solidFill = tintColor;

    final borderColor = isDark
        ? Colors.white.withValues(alpha: useBackdropBlur ? 0.24 : 0.22)
        : Colors.white.withValues(alpha: useBackdropBlur ? 0.98 : 0.92);

    final borderWidth = useBackdropBlur ? 1.35 : 1.15;

    final shadowColor = isDark
        ? Colors.black.withValues(alpha: useBackdropBlur ? 0.48 : 0.30)
        : const Color(0xFF0A2418).withValues(alpha: useBackdropBlur ? 0.12 : 0.07);

    final surfaceDecoration = BoxDecoration(
      color: solidFill,
      gradient: fillGradient,
      borderRadius: radius,
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: [
        BoxShadow(
          color: shadowColor,
          blurRadius: useBackdropBlur ? 18 : 12,
          offset: Offset(0, useBackdropBlur ? 8 : 6),
        ),
      ],
    );

    return Container(
      padding: padding,
      decoration: surfaceDecoration,
      child: child,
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

/// Consistent section header placed outside glass cards (icon + title).
class GlassSectionHeader extends StatelessWidget {
  const GlassSectionHeader({
    super.key,
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final accent = LiquidGlassTheme.readableAccent(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill chip displaying an optional medicine recipient.
class RecipientChip extends StatelessWidget {
  const RecipientChip({
    super.key,
    required this.recipient,
  });

  final String? recipient;

  @override
  Widget build(BuildContext context) {
    final trimmed = recipient?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = LiquidGlassTheme.readableAccent(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LiquidGlassTheme.accent.withValues(alpha: isDark ? 0.16 : 0.14),
        borderRadius: GlassTokens.pillBorderRadius,
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.36 : 0.30),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_outline_rounded, size: 13, color: accent),
            const SizedBox(width: 4),
            Text(
              trimmed,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
