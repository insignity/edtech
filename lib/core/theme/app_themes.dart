import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

part 'app_colors.dart';
part 'app_input_decoration.dart';
part 'app_palette.dart';
part 'app_typography.dart';

abstract class AppThemes {
  /// Kept for code that predates the dark theme.
  static final mobile = light;

  static final light = _build(Brightness.light, AppPalette.light);
  static final dark = _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette p) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
        primary: p.primary,
        secondary: AppColors.accent,
        error: brightness == Brightness.dark ? p.errorText : AppColors.error,
        surface: p.surface,
        onSurface: p.darkText,
      ),
      scaffoldBackgroundColor: p.background,
      extensions: [p],
      textTheme: AppTextTheme.of(p),
      inputDecorationTheme: AppInputDecorationTheme.of(p),

      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: p.border,
        centerTitle: true,
        iconTheme: IconThemeData(color: p.darkText),
        titleTextStyle: GoogleFonts.manrope(
          fontWeight: FontWeight.w700,
          fontSize: 17,
          color: p.darkText,
        ),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: p.surface,
        selectedItemColor: p.primary,
        unselectedItemColor: p.grayMuted,
        selectedLabelStyle: GoogleFonts.manrope(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: GoogleFonts.manrope(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
        elevation: 8,
        type: BottomNavigationBarType.fixed,
      ),

      // Filled surface, no border — matches the design's card language.
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.grayLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
      ),

      snackBarTheme: SnackBarThemeData(
        contentTextStyle: GoogleFonts.manrope(
          fontSize: 14,
          color: AppColors.onPrimary,
        ),
      ),

      // Pill CTA: brand fill, white label, weight 500.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(
            GoogleFonts.manrope(fontWeight: FontWeight.w500, fontSize: 15),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 15, horizontal: 22),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.grayLight;
            if (states.contains(WidgetState.pressed)) return p.primaryPressed;
            return p.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.grayMuted;
            return AppColors.onPrimary;
          }),
        ),
      ),

      // Secondary pill: surface fill, neutral border and label.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(
            GoogleFonts.manrope(fontWeight: FontWeight.w500, fontSize: 15),
          ),
          backgroundColor: WidgetStatePropertyAll(p.surface),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.grayMuted;
            return p.gray;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: p.border)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 15, horizontal: 22),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(
            GoogleFonts.manrope(fontWeight: FontWeight.w500, fontSize: 15),
          ),
          foregroundColor: WidgetStatePropertyAll(p.primary),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
      ),

      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 0),
    );
  }
}
