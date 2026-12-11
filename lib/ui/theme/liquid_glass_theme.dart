import 'package:flutter/material.dart';
import 'package:taricordi/ui/widgets/ambient_cloud_background.dart';

/// Unified shape and spacing tokens for the Liquid Glass design system.
///
/// Strictly limits the app to 3 radii:
/// - [cardRadius] (24): cards, sheets, dialogs
/// - [inputRadius] (16): text fields, dropdowns, inner containers
/// - [pillRadius] (999): buttons, chips, nav bar, badges, segmented controls
class GlassTokens {
  GlassTokens._();

  static const double cardRadius = 18.0;
  static const double inputRadius = 12.0;
  static const double pillRadius = 999.0;

  static final BorderRadius cardBorderRadius = BorderRadius.circular(cardRadius);
  static final BorderRadius inputBorderRadius = BorderRadius.circular(inputRadius);
  static final BorderRadius pillBorderRadius = BorderRadius.circular(pillRadius);
}

class LiquidGlassTheme {
  LiquidGlassTheme._();

  /// Primary brand accent across both Light and Dark themes.
  static const Color accent = Color(0xFF32FA86);

  /// Deep high-contrast ink used on top of [accent] fills (~11.5:1 contrast).
  static const Color onAccent = Color(0xFF042614);

  /// Darker companion emerald for foreground text/icons placed directly on
  /// light frosted glass surfaces (ensures WCAG AA+ readability).
  static const Color lightReadableAccent = Color(0xFF067A3B);

  static const Color _lightError = Color(0xFFE5484D);
  static const Color _lightInk = Color(0xFF0B1410);
  static const Color _lightMuted = Color(0xFF52635B);

  static const Color _darkError = Color(0xFFFF6B6B);
  static const Color _darkInk = Color(0xFFF1F7F4);
  static const Color _darkMuted = Color(0xFF94A89F);

  /// Returns a readable accent color for text/icons rendered on top of glass.
  static Color readableAccent(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? accent
        : lightReadableAccent;
  }

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: Color(0xFFD1FDE3),
      onPrimaryContainer: Color(0xFF043B1D),
      secondary: lightReadableAccent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFD8F7E6),
      onSecondaryContainer: Color(0xFF053D1F),
      error: _lightError,
      onError: Colors.white,
      errorContainer: Color(0xFFFDE8E8),
      onErrorContainer: Color(0xFF9B1C1C),
      surface: Color(0xFFF6FAF8),
      onSurface: _lightInk,
      onSurfaceVariant: _lightMuted,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Color(0xFFF2F8F5),
      surfaceContainer: Color(0xFFEBF4EF),
      surfaceContainerHigh: Color(0xFFE2EFE8),
      surfaceContainerHighest: Color(0xFFD8E8DF),
      outline: Color(0xFFBDD0C6),
      outlineVariant: Color(0xFFDCE7E1),
    );
    return _buildTheme(scheme);
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: Color(0xFF0B3B22),
      onPrimaryContainer: Color(0xFFA8FFD0),
      secondary: accent,
      onSecondary: onAccent,
      secondaryContainer: Color(0xFF0E3823),
      onSecondaryContainer: Color(0xFFA8FFD0),
      error: _darkError,
      onError: Color(0xFF2B0707),
      errorContainer: Color(0xFF3F1215),
      onErrorContainer: Color(0xFFFFB4B4),
      surface: Color(0xFF0C1412),
      onSurface: _darkInk,
      onSurfaceVariant: _darkMuted,
      surfaceContainerLowest: Color(0xFF060B0A),
      surfaceContainerLow: Color(0xFF0F1917),
      surfaceContainer: Color(0xFF152320),
      surfaceContainerHigh: Color(0xFF1C2D29),
      surfaceContainerHighest: Color(0xFF243833),
      outline: Color(0xFF314741),
      outlineVariant: Color(0xFF1D2E29),
    );
    return _buildTheme(scheme);
  }

  static ThemeData _buildTheme(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    final fgAccent = isDark ? accent : lightReadableAccent;
    final subtleBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : scheme.onSurface.withValues(alpha: 0.12);
    final inputFill = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.white.withValues(alpha: 0.55);

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          shape: const StadiumBorder(),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fgAccent,
          shape: const StadiumBorder(),
          side: BorderSide(color: subtleBorder),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: fgAccent,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: subtleBorder),
        backgroundColor: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.48),
        selectedColor: accent.withValues(alpha: isDark ? 0.24 : 0.34),
        checkmarkColor: fgAccent,
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: isDark ? accent : onAccent,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: GlassTokens.inputBorderRadius,
          borderSide: BorderSide(color: subtleBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: GlassTokens.inputBorderRadius,
          borderSide: BorderSide(color: subtleBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: GlassTokens.inputBorderRadius,
          borderSide: BorderSide(color: fgAccent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: GlassTokens.inputBorderRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: GlassTokens.inputBorderRadius,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.75)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? const Color(0xFF101C18) : const Color(0xFFF9FCFA),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: GlassTokens.cardBorderRadius,
          side: BorderSide(color: subtleBorder),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xFF101C18) : const Color(0xFFF9FCFA),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return onAccent;
          return isDark ? Colors.white70 : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return isDark
              ? Colors.white.withValues(alpha: 0.16)
              : scheme.onSurface.withValues(alpha: 0.14);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(
        color: subtleBorder,
        thickness: 1,
        space: 1,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          color: scheme.onSurface,
        ),
        headlineSmall: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: scheme.onSurface,
        ),
        titleLarge: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: scheme.onSurface,
        ),
        titleMedium: TextStyle(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: scheme.onSurface,
        ),
        titleSmall: TextStyle(
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant,
        ),
        bodySmall: TextStyle(
          color: scheme.onSurfaceVariant,
        ),
        labelSmall: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Static fallback canvas decoration (used when ambient clouds are not mounted).
  static BoxDecoration backgroundDecoration(Brightness brightness) {
    return BoxDecoration(
      color: brightness == Brightness.dark
          ? AmbientCloudPalette.darkCanvas
          : AmbientCloudPalette.lightCanvas,
    );
  }
}
