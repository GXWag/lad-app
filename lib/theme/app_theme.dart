import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppGradients {
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.violet, Color(0xFF9B7BFF), AppColors.mint],
    stops: [0.0, 0.52, 1.0],
  );

  static const heroGlass = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xF5FFFFFF), Color(0xE0EDE2FF), Color(0xC7DEFFF6)],
    stops: [0.0, 0.48, 1.0],
  );

  static const sparkline = LinearGradient(
    colors: [AppColors.violet, Color(0xFF9B7BFF), AppColors.mint],
  );

  static const mintPill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE4FBF3), Color(0xFFCDF5E8)],
  );

  static const coralPill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFEEE8), Color(0xFFFFD8CD)],
  );
}

abstract final class AppShadows {
  static List<BoxShadow> get glass => [
    BoxShadow(
      color: AppColors.violet.withValues(alpha: 0.22),
      blurRadius: 40,
      offset: const Offset(0, 18),
    ),
    BoxShadow(
      color: AppColors.white.withValues(alpha: 0.72),
      blurRadius: 1,
      offset: const Offset(0, -1),
    ),
  ];

  static List<BoxShadow> get clay => [
    BoxShadow(
      color: const Color(0xFFC9A98F).withValues(alpha: 0.22),
      blurRadius: 26,
      offset: const Offset(0, 12),
    ),
  ];

  static List<BoxShadow> get dock => [
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.12),
      blurRadius: 30,
      offset: const Offset(0, 12),
    ),
  ];

  static List<BoxShadow> get fab => [
    BoxShadow(
      color: AppColors.violet.withValues(alpha: 0.38),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

abstract final class AppTheme {
  static ThemeData get light {
    final textTheme = const TextTheme(
      displayLarge: TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.4,
        height: 1.05,
        color: AppColors.ink,
      ),
      headlineLarge: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.1,
        color: AppColors.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.15,
        color: AppColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        color: AppColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      bodyLarge: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: AppColors.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: AppColors.inkSoft,
      ),
      bodySmall: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: AppColors.inkMuted,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      labelMedium: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.inkSoft,
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: AppColors.inkMuted,
      ),
    ).apply(fontFamily: 'Manrope');

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Manrope',
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: AppColors.violet,
            brightness: Brightness.light,
          ).copyWith(
            primary: AppColors.violet,
            secondary: AppColors.mint,
            surface: AppColors.background,
            onSurface: AppColors.ink,
          ),
    );
  }
}
