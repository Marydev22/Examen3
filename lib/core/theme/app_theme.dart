import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const ocean = Color(0xFF025373);
  static const night = Color(0xFF011F26);
  static const cyan = Color(0xFF04C4D9);
  static const aqua = Color(0xFF05F2DB);
  static const lime = Color(0xFFE1F2BD);

  /// Fuera de la paleta: se reserva para alertas de conducción.
  static const coral = Color(0xFFFF6B5E);

  static const mist = Color(0xFFF2F8F9);
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  /// Pantalla del conductor: fondo oscuro para no deslumbrar al volante.
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.ocean,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? AppColors.cyan : AppColors.ocean,
          onPrimary: isDark ? AppColors.night : Colors.white,
          secondary: AppColors.aqua,
          onSecondary: AppColors.night,
          error: AppColors.coral,
          onError: AppColors.night,
          surface: isDark ? AppColors.night : AppColors.mist,
          onSurface: isDark ? Colors.white : AppColors.night,
          surfaceContainer: isDark ? const Color(0xFF07313B) : Colors.white,
        );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
