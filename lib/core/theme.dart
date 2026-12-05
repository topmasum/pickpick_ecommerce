import 'package:flutter/material.dart';

/// Brand colors sampled from the Pick Pick logo.
/// The `static const` ones are the same in light and dark mode; the getters
/// below switch with the theme (app.dart sets [isDark] before building).
class AppColors {
  /// true while the app shows the dark theme
  static bool isDark = false;

  static const purple = Color(0xFF361A59); // main brand / filled buttons
  static const purpleDark = Color(0xFF23073E); // bag shadow
  static const violet = Color(0xFF7B2C8F); // mid tone for gradients
  static const pink = Color(0xFFEE348E); // handle / second "Pick"
  static const pinkLight = Color(0xFFFF7AB6);

  // ----- these change with light / dark mode -----
  /// Page background
  static Color get background => isDark ? const Color(0xFF120B1C) : const Color(0xFFF7F3FB);

  /// Cards, sheets, bars, input fields
  static Color get surface => isDark ? const Color(0xFF1E1530) : Colors.white;

  /// Light purple tint for chips, placeholders, tags
  static Color get surfaceTint => isDark ? const Color(0xFF2B2042) : const Color(0xFFF1E9FA);

  /// Lines, outlines, disabled fills
  static Color get border => isDark ? const Color(0xFF3A2D55) : const Color(0xFFE6DDF0);

  /// Main text
  static Color get text => isDark ? const Color(0xFFF3EEF9) : const Color(0xFF1E1230);

  /// Secondary text
  static Color get muted => isDark ? const Color(0xFFB4A8C8) : const Color(0xFF7A6C8C);

  /// Disabled / sold-out text
  static Color get faint => isDark ? const Color(0xFF6F6385) : const Color(0xFFB5AEBD);

  /// Purple used as TEXT or ICON color (dark purple is unreadable on a dark page)
  static Color get ink => isDark ? const Color(0xFFD6C2F5) : purple;

  /// Violet used as TEXT or ICON color
  static Color get inkSoft => isDark ? const Color(0xFFE1A9F2) : violet;

  /// Error box background / text
  static Color get dangerBg => isDark ? const Color(0xFF3A1622) : const Color(0xFFFFEBEE);
  static Color get dangerText => isDark ? const Color(0xFFFF9EAE) : const Color(0xFFC62828);

  /// Success / warning box backgrounds
  static Color get successBg => isDark ? const Color(0xFF13321F) : const Color(0xFFE8F5E9);
  static Color get warningBg => isDark ? const Color(0xFF3A2A10) : const Color(0xFFFFF3E0);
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
  /// Very light purple-pink wash (dark mode: deep purple wash)
  static LinearGradient get soft => LinearGradient(
        colors: AppColors.isDark
            ? const [Color(0xFF2A1D42), Color(0xFF34183A)]
            : const [Color(0xFFF3EAFF), Color(0xFFFFEAF4)],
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
          color: AppColors.isDark ? Colors.black.withValues(alpha: 0.35) : AppColors.purple.withValues(alpha: 0.08),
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

  /// Bundled in assets/fonts (see pubspec.yaml), so it works offline with every weight
  static const font = 'Poppins';

  static ThemeData get light => build(false);
  static ThemeData get dark => build(true);

  static ThemeData build(bool dark) {
    AppColors.isDark = dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: dark ? const Color(0xFFB99AF0) : AppColors.purple,
      onPrimary: dark ? AppColors.purpleDark : Colors.white,
      secondary: AppColors.pink,
      onSecondary: Colors.white,
      tertiary: AppColors.violet,
      surface: AppColors.surface,
      onSurface: AppColors.text,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: font);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        labelStyle: TextStyle(color: AppColors.muted),
        hintStyle: TextStyle(color: AppColors.faint),
        prefixIconColor: AppColors.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.pink, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: dark ? AppColors.violet : AppColors.purple,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: BorderSide(color: AppColors.ink, width: 1.5),
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(fontFamily: font, fontWeight: FontWeight.w600, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? AppColors.pinkLight : AppColors.pink,
          textStyle: const TextStyle(fontFamily: font, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: AppColors.border),
        backgroundColor: AppColors.surface,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pink,
        foregroundColor: Colors.white,
        shape: StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF2E2346) : AppColors.purpleDark,
        contentTextStyle: const TextStyle(fontFamily: font, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        // less empty space around dialogs so forms get more width on phones
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.surface),
      drawerTheme: DrawerThemeData(backgroundColor: AppColors.surface),
      badgeTheme: const BadgeThemeData(backgroundColor: AppColors.pink),
      dividerTheme: DividerThemeData(color: AppColors.border),
    );
  }
}
