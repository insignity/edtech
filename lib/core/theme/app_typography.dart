part of 'app_themes.dart';

abstract class AppFonts {
  /// Bundled in assets/fonts. Fjord One has one weight, 400, for body text and
  /// headlines alike.
  static const String family = 'Fjord One';

  static TextStyle text({
    Color? color,
    double? fontSize,
    FontWeight? fontWeight,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: family,
    color: color,
    fontSize: fontSize,
    // One weight only: asking for bold would make Flutter fake it by smearing
    // the glyphs, so emphasis comes from size and colour instead.
    fontWeight: FontWeight.w400,
    height: height,
    letterSpacing: letterSpacing,
  );
}

class AppTextTheme {
  // Fjord One, a single weight (400).
  static TextTheme get mobile => of(AppPalette.light);

  static TextTheme of(AppPalette p) => TextTheme(
    displaySmall: AppFonts.text(
      fontWeight: FontWeight.w700,
      fontSize: 38,
      height: 1.1,
      color: p.darkText,
    ),
    headlineMedium: AppFonts.text(
      fontWeight: FontWeight.w700,
      fontSize: 26,
      height: 1.25,
      color: p.darkText,
    ),
    headlineSmall: AppFonts.text(
      fontWeight: FontWeight.w700,
      fontSize: 22,
      height: 1.3,
      color: p.darkText,
    ),
    titleLarge: AppFonts.text(
      fontWeight: FontWeight.w700,
      fontSize: 17,
      height: 1.4,
      color: p.darkText,
    ),
    titleMedium: AppFonts.text(
      fontWeight: FontWeight.w500,
      fontSize: 15,
      height: 1.4,
      color: p.darkText,
    ),
    bodyLarge: AppFonts.text(
      fontWeight: FontWeight.w400,
      fontSize: 15,
      height: 1.55,
      color: p.gray,
    ),
    bodyMedium: AppFonts.text(
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.5,
      color: p.gray,
    ),
    labelLarge: AppFonts.text(
      fontWeight: FontWeight.w500,
      fontSize: 15,
      height: 1.4,
    ),
    labelMedium: AppFonts.text(
      fontWeight: FontWeight.w500,
      fontSize: 13,
      height: 1.4,
      color: p.gray,
    ),
    // Pill badges and uppercase section labels.
    labelSmall: AppFonts.text(
      fontWeight: FontWeight.w700,
      fontSize: 11,
      height: 1.3,
      letterSpacing: 0.5,
      color: p.gray,
    ),
  );
}

extension AppTextThemeExtension on TextTheme {
  TextStyle? get hM => headlineMedium;
  TextStyle? get hS => headlineSmall;
  TextStyle? get tL => titleLarge;
  TextStyle? get tM => titleMedium;
  TextStyle? get bL => bodyLarge;
  TextStyle? get bM => bodyMedium;
  TextStyle? get lL => labelLarge;
  TextStyle? get lM => labelMedium;
  TextStyle? get lS => labelSmall;
}

extension AppTextStyleExtension on TextStyle {
  TextStyle get bold => copyWith(fontWeight: FontWeight.bold);
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);
  TextStyle get regular => copyWith(fontWeight: FontWeight.normal);
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get italic => copyWith(fontStyle: FontStyle.italic);
  TextStyle get underline => copyWith(decoration: TextDecoration.underline);

  double? get lineHeight =>
      fontSize != null && height != null ? fontSize! * height! : null;

  TextStyle opacity(int percent) {
    assert(percent >= 0 && percent <= 100);
    return copyWith(color: color?.withOpacity(percent / 100.0));
  }

  TextStyle size(double size) => copyWith(fontSize: size);
  TextStyle weight(FontWeight weight) => copyWith(fontWeight: weight);
  TextStyle fontStyle(FontStyle fontStyle) => copyWith(fontStyle: fontStyle);

  TextStyle operator +(Color? color) => copyWith(color: color);
}
