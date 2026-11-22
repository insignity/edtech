import 'package:edtech/core/services/theme/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts light, the look the app has always had', () async {
    final service = ThemeService();
    await service.load();

    expect(service.value, ThemeMode.light);
  });

  test('a chosen theme is applied at once and notifies listeners', () async {
    final service = ThemeService();
    final seen = <ThemeMode>[];
    service.addListener(() => seen.add(service.value));

    await service.setMode(ThemeMode.dark);

    expect(service.value, ThemeMode.dark);
    expect(seen, [ThemeMode.dark]);
  });

  test('the choice survives a restart', () async {
    await ThemeService().setMode(ThemeMode.dark);

    final afterRestart = ThemeService();
    await afterRestart.load();

    expect(afterRestart.value, ThemeMode.dark);
  });

  test('system is remembered too', () async {
    await ThemeService().setMode(ThemeMode.system);

    final afterRestart = ThemeService();
    await afterRestart.load();

    expect(afterRestart.value, ThemeMode.system);
  });

  test('an unknown stored value falls back to light', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'sepia'});

    final service = ThemeService();
    await service.load();

    expect(service.value, ThemeMode.light);
  });
}
