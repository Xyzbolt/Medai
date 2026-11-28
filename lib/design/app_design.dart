import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ---------------------------------------------------------------------------
/// MedAI design system
/// ---------------------------------------------------------------------------
/// Everything visual is driven by [AppDesignConfig]. Change it in one place
/// (via [AppDesign.instance.use]) and the whole app updates — that is what
/// makes the design "universally adjustable".
///
/// Current preset: moody and dark, flat (square corners, no shadows).

/// Palette. Dark, low-saturation, calm.
class AppColors {
  AppColors._();

  /// Brand colours mirrored from the default preset. Prefer the
  /// `ColorScheme` inside widgets so the preset stays adjustable.
  static const Color primary = Color(0xFF7FAE9F); // muted sage-teal
  static const Color accent = Color(0xFF9E8CC9); // dusty violet

  static const Color background = Color(0xFF0E1114);
  static const Color surface = Color(0xFF14181D);
  static const Color surfaceMuted = Color(0xFF1C2228);

  static const Color textPrimary = Color(0xFFE6EAED);
  static const Color textSecondary = Color(0xFF98A2AB);
  static const Color textMuted = Color(0xFF5E6873);
  static const Color textOnBrand = Color(0xFF0E1114);

  static const Color border = Color(0xFF242B32);
  static const Color success = Color(0xFF7FB08A);
  static const Color warning = Color(0xFFD2A868);
  static const Color danger = Color(0xFFC97B74);
}

/// Spacing scale (fixed 4pt grid).
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  static const EdgeInsets screen = EdgeInsets.symmetric(
    horizontal: 22,
    vertical: 16,
  );
  static const EdgeInsets card = EdgeInsets.all(18);
}

/// The adjustable design preset.
@immutable
class AppDesignConfig {
  const AppDesignConfig({
    required this.brightness,
    required this.primary,
    required this.accent,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.shadows,
    required this.displayFont,
    required this.bodyFont,
  });

  final Brightness brightness;
  final Color primary;
  final Color accent;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final List<BoxShadow> shadows;
  final String displayFont;
  final String bodyFont;

  /// Current look: moody dark, square, shadow-less, Play headings + Roboto.
  static const AppDesignConfig flat = AppDesignConfig(
    brightness: Brightness.dark,
    primary: AppColors.primary,
    accent: AppColors.accent,
    radiusSm: 0,
    radiusMd: 0,
    radiusLg: 0,
    shadows: <BoxShadow>[],
    displayFont: 'Play',
    bodyFont: 'Roboto',
  );

  AppDesignConfig copyWith({
    Brightness? brightness,
    Color? primary,
    Color? accent,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    List<BoxShadow>? shadows,
    String? displayFont,
    String? bodyFont,
  }) {
    return AppDesignConfig(
      brightness: brightness ?? this.brightness,
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      shadows: shadows ?? this.shadows,
      displayFont: displayFont ?? this.displayFont,
      bodyFont: bodyFont ?? this.bodyFont,
    );
  }
}

/// Holds the active preset and notifies listeners when it changes.
///
/// Usage from anywhere:
/// ```dart
/// AppDesign.instance.use(AppDesignConfig.flat.copyWith(radiusMd: 12));
/// ```
class AppDesign extends ChangeNotifier {
  AppDesign._();

  static final AppDesign instance = AppDesign._();

  AppDesignConfig _config = AppDesignConfig.flat;

  AppDesignConfig get config => _config;

  void use(AppDesignConfig config) {
    _config = config;
    notifyListeners();
  }
}

/// Shape tokens exposed through the [Theme] so widgets can stay preset-agnostic.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.shadows,
  });

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final List<BoxShadow> shadows;

  factory AppTokens.fromConfig(AppDesignConfig config) => AppTokens(
    radiusSm: config.radiusSm,
    radiusMd: config.radiusMd,
    radiusLg: config.radiusLg,
    shadows: config.shadows,
  );

  BorderRadius get borderSm => BorderRadius.circular(radiusSm);
  BorderRadius get borderMd => BorderRadius.circular(radiusMd);
  BorderRadius get borderLg => BorderRadius.circular(radiusLg);

  @override
  AppTokens copyWith({
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    List<BoxShadow>? shadows,
  }) {
    return AppTokens(
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      shadows: shadows ?? this.shadows,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      radiusSm: _lerp(radiusSm, other.radiusSm, t),
      radiusMd: _lerp(radiusMd, other.radiusMd, t),
      radiusLg: _lerp(radiusLg, other.radiusLg, t),
      shadows: t < 0.5 ? shadows : other.shadows,
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

/// Convenient access to the active shape tokens.
extension AppTokensContext on BuildContext {
  AppTokens get tokens =>
      Theme.of(this).extension<AppTokens>() ??
      AppTokens.fromConfig(AppDesignConfig.flat);
}

/// Type scale (sizes/weights). Families are applied by [AppTheme].
class AppTypography {
  AppTypography._();

  static const TextTheme textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: -0.5,
    ),
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.3,
    ),
    headlineSmall: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontSize: 15.5,
      fontWeight: FontWeight.w500,
      height: 1.3,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5),
    bodyMedium: TextStyle(fontSize: 14, height: 1.5),
    bodySmall: TextStyle(fontSize: 12.5, height: 1.45),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
    ),
  );
}

/// Builds [ThemeData] from an [AppDesignConfig].
class AppTheme {
  AppTheme._();

  static ThemeData build(AppDesignConfig config) {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: config.primary,
          brightness: config.brightness,
        ).copyWith(
          primary: config.primary,
          onPrimary: AppColors.textOnBrand,
          primaryContainer: _tint(config.primary),
          onPrimaryContainer: config.primary,
          secondary: config.accent,
          onSecondary: AppColors.textOnBrand,
          secondaryContainer: _tint(config.accent),
          onSecondaryContainer: config.accent,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          surfaceContainerLowest: AppColors.background,
          surfaceContainerLow: AppColors.surface,
          surfaceContainer: AppColors.surfaceMuted,
          outline: AppColors.border,
          error: AppColors.danger,
        );

    final TextTheme text = _textTheme(config).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    final AppTokens tokens = AppTokens.fromConfig(config);
    final BorderRadius control = BorderRadius.circular(config.radiusMd);

    return ThemeData(
      brightness: config.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarThemeData(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: tokens.borderLg),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: const TextStyle(color: AppColors.textMuted),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        border: _inputBorder(AppColors.border, control),
        enabledBorder: _inputBorder(AppColors.border, control),
        focusedBorder: _inputBorder(config.primary, control, width: 1.2),
        errorBorder: _inputBorder(AppColors.danger, control),
        focusedErrorBorder: _inputBorder(AppColors.danger, control, width: 1.2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: config.primary,
          foregroundColor: AppColors.textOnBrand,
          minimumSize: const Size.fromHeight(54),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: AppColors.border),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: config.primary,
          textStyle: text.labelLarge,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnBrand;
          }
          return AppColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return config.primary;
          }
          return AppColors.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? config.primary
              : AppColors.border,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceMuted,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
      ),
    );
  }

  static TextTheme _textTheme(AppDesignConfig config) {
    final TextTheme base = AppTypography.textTheme;
    TextStyle? title(TextStyle? s) => _font(s, config.displayFont);
    TextStyle? body(TextStyle? s) => _font(s, config.bodyFont);
    return base.copyWith(
      displaySmall: title(base.displaySmall),
      headlineMedium: title(base.headlineMedium),
      headlineSmall: title(base.headlineSmall),
      titleLarge: title(base.titleLarge),
      titleMedium: body(base.titleMedium),
      bodyLarge: body(base.bodyLarge),
      bodyMedium: body(base.bodyMedium),
      bodySmall: body(base.bodySmall),
      labelLarge: body(base.labelLarge),
      labelSmall: body(base.labelSmall),
    );
  }

  /// Resolves a Google Font by name, falling back to the raw style.
  static TextStyle? _font(TextStyle? style, String font) {
    if (style == null) return null;
    switch (font) {
      case 'Play':
        return GoogleFonts.play(textStyle: style);
      case 'Roboto':
        return GoogleFonts.roboto(textStyle: style);
      default:
        return style.copyWith(fontFamily: font);
    }
  }

  static Color _tint(Color color) =>
      Color.alphaBlend(color.withValues(alpha: 0.16), AppColors.surface);

  static OutlineInputBorder _inputBorder(
    Color color,
    BorderRadius radius, {
    double width = 1,
  }) {
    return OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
