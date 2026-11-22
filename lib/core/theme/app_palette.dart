part of 'app_themes.dart';

/// Every colour that has to change between the light and the dark theme.
///
/// The names follow [AppColors] on purpose (`white` became [surface]), so a
/// colour moves from `AppColors.gray` to `context.palette.gray` unchanged in
/// meaning. Brand and status colours that read well on both grounds stay in
/// [AppColors].
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// The screen itself.
  final Color background;

  /// Cards, sheets, bars — the layer above [background].
  final Color surface;

  /// Quiet fills: inputs, meters, chips.
  final Color grayLight;

  final Color border;

  /// Headings and body text.
  final Color darkText;

  /// Captions and secondary text.
  final Color gray;

  /// Hints and disabled text.
  final Color grayMuted;

  /// The brand colour for buttons and links. Lighter in the dark theme so it
  /// keeps its contrast against a dark ground.
  final Color primary;
  final Color primaryPressed;

  /// Tinted fills and the text that sits on them.
  final Color primaryLight;
  final Color primarySoft;
  final Color onPrimaryLight;

  final Color successLight;
  final Color warningLight;
  final Color errorLight;

  /// Status colours for text and icons on a tint, where the plain
  /// [AppColors.success] would sink into a dark tint.
  final Color successText;
  final Color warningText;
  final Color errorText;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.grayLight,
    required this.border,
    required this.darkText,
    required this.gray,
    required this.grayMuted,
    required this.primary,
    required this.primaryPressed,
    required this.primaryLight,
    required this.primarySoft,
    required this.onPrimaryLight,
    required this.successLight,
    required this.warningLight,
    required this.errorLight,
    required this.successText,
    required this.warningText,
    required this.errorText,
  });

  static const light = AppPalette(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    grayLight: Color(0xFFF4F3F7),
    border: Color(0xFFE4E2EC),
    darkText: Color(0xFF232130),
    gray: Color(0xFF6F6C7E),
    grayMuted: Color(0xFF9B98A8),
    primary: AppColors.primary,
    primaryPressed: AppColors.primaryDark,
    primaryLight: Color(0xFFF0EEF8),
    primarySoft: Color(0xFFD5D1EA),
    onPrimaryLight: AppColors.primaryDeep,
    successLight: Color(0xFFE7F0EC),
    warningLight: Color(0xFFF6EFDF),
    errorLight: Color(0xFFF7E9E7),
    successText: AppColors.success,
    warningText: AppColors.warning,
    errorText: AppColors.error,
  );

  // A violet-black ground with the lavender brand kept, rather than a neutral
  // grey that would drain the identity out of the app.
  static const dark = AppPalette(
    background: Color(0xFF121118),
    surface: Color(0xFF1C1A25),
    grayLight: Color(0xFF26232F),
    border: Color(0xFF353240),
    darkText: Color(0xFFF3F1F8),
    gray: Color(0xFFA8A5B6),
    grayMuted: Color(0xFF7D7A8C),
    primary: Color(0xFF7F75BD),
    primaryPressed: Color(0xFF6E64A6),
    primaryLight: Color(0xFF2A2644),
    primarySoft: Color(0xFF463F73),
    onPrimaryLight: Color(0xFFD5D1EA),
    successLight: Color(0xFF1F3029),
    warningLight: Color(0xFF332B1B),
    errorLight: Color(0xFF37201E),
    successText: Color(0xFF6FC2A4),
    warningText: Color(0xFFD9B568),
    errorText: Color(0xFFE48D84),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? grayLight,
    Color? border,
    Color? darkText,
    Color? gray,
    Color? grayMuted,
    Color? primary,
    Color? primaryPressed,
    Color? primaryLight,
    Color? primarySoft,
    Color? onPrimaryLight,
    Color? successLight,
    Color? warningLight,
    Color? errorLight,
    Color? successText,
    Color? warningText,
    Color? errorText,
  }) => AppPalette(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    grayLight: grayLight ?? this.grayLight,
    border: border ?? this.border,
    darkText: darkText ?? this.darkText,
    gray: gray ?? this.gray,
    grayMuted: grayMuted ?? this.grayMuted,
    primary: primary ?? this.primary,
    primaryPressed: primaryPressed ?? this.primaryPressed,
    primaryLight: primaryLight ?? this.primaryLight,
    primarySoft: primarySoft ?? this.primarySoft,
    onPrimaryLight: onPrimaryLight ?? this.onPrimaryLight,
    successLight: successLight ?? this.successLight,
    warningLight: warningLight ?? this.warningLight,
    errorLight: errorLight ?? this.errorLight,
    successText: successText ?? this.successText,
    warningText: warningText ?? this.warningText,
    errorText: errorText ?? this.errorText,
  );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      grayLight: mix(grayLight, other.grayLight),
      border: mix(border, other.border),
      darkText: mix(darkText, other.darkText),
      gray: mix(gray, other.gray),
      grayMuted: mix(grayMuted, other.grayMuted),
      primary: mix(primary, other.primary),
      primaryPressed: mix(primaryPressed, other.primaryPressed),
      primaryLight: mix(primaryLight, other.primaryLight),
      primarySoft: mix(primarySoft, other.primarySoft),
      onPrimaryLight: mix(onPrimaryLight, other.onPrimaryLight),
      successLight: mix(successLight, other.successLight),
      warningLight: mix(warningLight, other.warningLight),
      errorLight: mix(errorLight, other.errorLight),
      successText: mix(successText, other.successText),
      warningText: mix(warningText, other.warningText),
      errorText: mix(errorText, other.errorText),
    );
  }
}

extension AppPaletteX on BuildContext {
  /// The colours of the theme currently showing.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
