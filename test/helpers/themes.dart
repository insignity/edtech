import 'dart:async';

import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

/// The app's two themes, built where google_fonts cannot hurt a test.
///
/// Building a theme asks google_fonts for Manrope, which tries to download it;
/// with no network in tests that fails later, as an uncaught async error that
/// lands on whatever test happens to be running. The fonts are irrelevant to
/// what is being checked, so the failure is swallowed here.
({ThemeData light, ThemeData dark}) buildAppThemes() {
  late ThemeData light;
  late ThemeData dark;
  runZonedGuarded(() {
    light = AppThemes.light;
    dark = AppThemes.dark;
  }, (_, _) {});
  return (light: light, dark: dark);
}
