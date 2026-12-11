import 'package:flutter/material.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';

class FloatingGlassNavBar extends StatelessWidget {
  const FloatingGlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeColor = LiquidGlassTheme.readableAccent(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Map 0 -> -1.0 (left), 1 -> 0.0 (center), 2 -> 1.0 (right)
    final double indicatorAlignmentX = (currentIndex.clamp(0, 2) - 1).toDouble();

    return RepaintBoundary(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: GlassSurface(
            useBackdropBlur: true,
            blurSigma: 14,
          borderRadius: GlassTokens.pillBorderRadius,
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: 54,
            child: Stack(
              children: [
                // Smoothly sliding glass pill indicator
                AnimatedAlign(
                  alignment: Alignment(indicatorAlignmentX, 0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                    widthFactor: 1 / 3,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: LiquidGlassTheme.accent.withValues(alpha: isDark ? 0.20 : 0.28),
                        border: Border.all(
                          color: LiquidGlassTheme.accent.withValues(alpha: isDark ? 0.38 : 0.50),
                          width: 1.1,
                        ),
                        borderRadius: GlassTokens.pillBorderRadius,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _NavItem(
                      key: const Key('nav_tab_settings'),
                      icon: Icons.settings_rounded,
                      label: l10n.tabSettings,
                      selected: currentIndex == 0,
                      activeColor: activeColor,
                      onTap: () => onTap(0),
                    ),
                    _NavItem(
                      key: const Key('nav_tab_calendar'),
                      icon: Icons.calendar_today_rounded,
                      label: l10n.tabToday,
                      selected: currentIndex == 1,
                      activeColor: activeColor,
                      onTap: () => onTap(1),
                    ),
                    _NavItem(
                      key: const Key('nav_tab_medicines'),
                      icon: Icons.medication_rounded,
                      label: l10n.tabMedicines,
                      selected: currentIndex == 2,
                      activeColor: activeColor,
                      onTap: () => onTap(2),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inactiveColor = theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.72 : 0.60);
    final color = selected ? activeColor : inactiveColor;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: GlassTokens.pillBorderRadius,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 22, color: color),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
