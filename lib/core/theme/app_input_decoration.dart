part of 'app_themes.dart';

class AppInputDecorationTheme {
  static final borderRadius = BorderRadius.circular(16);

  static InputDecorationTheme get mobile => of(AppPalette.light);

  static InputDecorationTheme of(AppPalette p) => InputDecorationTheme(
    filled: true,
    fillColor: p.grayLight,
    labelStyle: GoogleFonts.manrope(color: p.gray, fontSize: 14),
    hintStyle: GoogleFonts.manrope(color: p.grayMuted, fontSize: 15),
    floatingLabelStyle: GoogleFonts.manrope(
      color: p.primary,
      fontSize: 12,
      fontWeight: FontWeight.w500,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide.none,
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: p.primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: const BorderSide(color: AppColors.error),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: const BorderSide(color: AppColors.error, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}
