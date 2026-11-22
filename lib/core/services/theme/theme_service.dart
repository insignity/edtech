import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/my_logger.dart';

/// Which theme the learner chose, remembered between launches.
///
/// Listen to it (it is a [ValueNotifier]) to rebuild when the choice changes.
class ThemeService extends ValueNotifier<ThemeMode> {
  static const _key = 'theme_mode';

  /// Light until the learner says otherwise — the look the app has always had.
  ThemeService() : super(ThemeMode.light);

  /// Reads the stored choice. Call once before the first frame so the app does
  /// not flash the wrong theme.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      value = _parse(prefs.getString(_key));
    } catch (e) {
      logger.w('Theme choice unavailable, using light: $e');
    }
  }

  /// Applies the choice at once and stores it. If storage fails the theme
  /// still changes, just for this run.
  Future<void> setMode(ThemeMode mode) async {
    value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (e) {
      logger.w('Could not store the theme choice: $e');
    }
  }

  static ThemeMode _parse(String? stored) => ThemeMode.values.firstWhere(
    (mode) => mode.name == stored,
    orElse: () => ThemeMode.light,
  );
}
