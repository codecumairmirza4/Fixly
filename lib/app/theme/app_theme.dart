import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ButtonStyle _feedback(Color color) => ButtonStyle(
    animationDuration: const Duration(milliseconds: 150),
    overlayColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return null;
      if (states.contains(WidgetState.pressed)) {
        return color.withValues(alpha: .14);
      }
      if (states.contains(WidgetState.focused)) {
        return color.withValues(alpha: .12);
      }
      if (states.contains(WidgetState.hovered)) {
        return color.withValues(alpha: .07);
      }
      return null;
    }),
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      splashFactory: InkRipple.splashFactory,
      hoverColor: AppColors.deepEmerald.withValues(alpha: .06),
      highlightColor: AppColors.deepEmerald.withValues(alpha: .07),
      splashColor: AppColors.deepEmerald.withValues(alpha: .10),
      iconButtonTheme: IconButtonThemeData(
        style: _feedback(AppColors.deepEmerald),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _feedback(AppColors.deepEmerald),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _feedback(AppColors.deepEmerald),
      ),
      filledButtonTheme: FilledButtonThemeData(style: _feedback(Colors.white)),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _feedback(AppColors.deepEmerald),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.deepEmerald
                : AppColors.lightSecondaryText,
          ),
        ),
      ),
      scaffoldBackgroundColor: AppColors.lightBackground,
      colorScheme: const ColorScheme.light(
        primary: AppColors.deepEmerald,
        secondary: AppColors.oceanTeal,
        surface: AppColors.lightSurface,
        error: AppColors.error,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBackground,
        foregroundColor: AppColors.lightText,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.lightText,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: AppColors.lightText,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: AppColors.lightText),
        bodyMedium: TextStyle(color: AppColors.lightSecondaryText),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      splashFactory: InkRipple.splashFactory,
      hoverColor: AppColors.oceanTeal.withValues(alpha: .06),
      highlightColor: AppColors.oceanTeal.withValues(alpha: .07),
      splashColor: AppColors.oceanTeal.withValues(alpha: .10),
      iconButtonTheme: IconButtonThemeData(
        style: _feedback(AppColors.oceanTeal),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _feedback(AppColors.oceanTeal),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _feedback(AppColors.oceanTeal),
      ),
      filledButtonTheme: FilledButtonThemeData(style: _feedback(Colors.black)),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _feedback(AppColors.oceanTeal),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.oceanTeal
                : AppColors.darkSecondaryText,
          ),
        ),
      ),
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.oceanTeal,
        secondary: AppColors.champagneGold,
        surface: AppColors.darkSurface,
        error: AppColors.error,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.darkText,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: AppColors.darkText,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: AppColors.darkText),
        bodyMedium: TextStyle(color: AppColors.darkSecondaryText),
      ),
    );
  }
}
