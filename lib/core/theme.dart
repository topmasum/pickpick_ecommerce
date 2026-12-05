import 'package:flutter/material.dart';

/// Brand colors sampled from the Pick Pick logo
class AppColors {
  static const purple = Color(0xFF361A59); // main brand / text "Pick"
  static const purpleDark = Color(0xFF23073E); // bag shadow
  static const violet = Color(0xFF7B2C8F); // mid tone for gradients
  static const pink = Color(0xFFEE348E); // handle / second "Pick"
  static const pinkLight = Color(0xFFFF7AB6);
  static const background = Color(0xFFF7F3FB); // very light lavender
  static const surfaceTint = Color(0xFFF1E9FA);
  static const text = Color(0xFF1E1230);
  static const muted = Color(0xFF7A6C8C);
}

/// Bold & colorful gradients used across the app
class AppGradients {
  static const brand = LinearGradient(
    colors: [AppColors.purple, AppColors.violet, AppColors.pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const pink = LinearGradient(
    colors: [AppColors.pink, AppColors.pinkLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const dark = LinearGradient(
    colors: [AppColors.purpleDark, AppColors.purple],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const soft = LinearGradient(
    colors: [Color(0xFFF3EAFF), Color(0xFFFFEAF4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Dark fade at the bottom of photos so white text stays readable
  static const photoShade = LinearGradient(
    colors: [Colors.transparent, Color(0xCC1E1230)],
    begin: Alignment.center,
    end: Alignment.bottomCenter,
  );
}

class AppShadows {
  static List<BoxShadow> get card => [
        BoxShadow(
          color: AppColors.purple.withValues(alpha: 0.08),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
  static List<BoxShadow> get glow => [
        BoxShadow(
          color: AppColors.pink.withValues(alpha: 0.35),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
}

class AppTheme {
  static const radius = 20.0;

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      primary: AppColors.purple,
      onPrimary: Colors.white,
      secondary: AppColors.pink,
      onSecondary: Colors.white,
      tertiary: AppColors.violet,
      surface: Colors.white,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.purple,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.purple),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE6DDF0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE6DDF0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.pink, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.purple,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.purple,
          side: const BorderSide(color: AppColors.purple, width: 1.5),
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.pink,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: const BorderSide(color: Color(0xFFE6DDF0)),
        backgroundColor: Colors.white,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pink,
        foregroundColor: Colors.white,
        shape: StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.purpleDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: AppColors.pink),
      dividerTheme: const DividerThemeData(color: Color(0xFFEDE6F4)),
    );
  }
}
