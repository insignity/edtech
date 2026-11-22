import 'dart:math' as math;

import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/themes.dart';

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  double luminance(Color c) {
    double channel(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  final la = luminance(a);
  final lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final themes = buildAppThemes();

  final palettes = {'light': AppPalette.light, 'dark': AppPalette.dark};

  for (final MapEntry(key: name, value: p) in palettes.entries) {
    group('$name palette is readable', () {
      test('body and secondary text on the screen and on cards', () {
        expect(contrast(p.darkText, p.background), greaterThanOrEqualTo(7));
        expect(contrast(p.darkText, p.surface), greaterThanOrEqualTo(7));
        expect(contrast(p.gray, p.background), greaterThanOrEqualTo(4.5));
        expect(contrast(p.gray, p.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(p.gray, p.grayLight), greaterThanOrEqualTo(4.5));
      });

      test('hints stay legible without competing with real text', () {
        // Hints are secondary by design: the light palette sits near 2.8.
        expect(contrast(p.grayMuted, p.background), greaterThanOrEqualTo(2.5));
        expect(contrast(p.grayMuted, p.grayLight), greaterThanOrEqualTo(2.5));
      });

      test('the brand colour works as a link or icon and under white text', () {
        expect(contrast(p.primary, p.background), greaterThanOrEqualTo(3));
        expect(contrast(p.primary, p.surface), greaterThanOrEqualTo(3));
        expect(
          contrast(AppColors.onPrimary, p.primary),
          greaterThanOrEqualTo(4),
        );
      });

      test('text on tinted fills', () {
        expect(
          contrast(p.onPrimaryLight, p.primaryLight),
          greaterThanOrEqualTo(7),
        );
        expect(
          contrast(p.successText, p.successLight),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(p.warningText, p.warningLight),
          greaterThanOrEqualTo(3),
        );
        expect(contrast(p.errorText, p.errorLight), greaterThanOrEqualTo(3));
        expect(contrast(p.errorText, p.background), greaterThanOrEqualTo(3));
        expect(contrast(p.successText, p.background), greaterThanOrEqualTo(3));
      });

      test('cards can be told from the screen', () {
        // Light separates them with a border, dark with a lighter surface.
        expect(
          contrast(p.border, p.surface) > 1.1 ||
              contrast(p.surface, p.background) > 1.1,
          isTrue,
        );
      });
    });
  }

  test('both themes carry their palette and report their brightness', () {
    expect(themes.light.brightness, Brightness.light);
    expect(themes.dark.brightness, Brightness.dark);
    expect(themes.light.extension<AppPalette>(), AppPalette.light);
    expect(themes.dark.extension<AppPalette>(), AppPalette.dark);
    expect(themes.dark.scaffoldBackgroundColor, AppPalette.dark.background);
  });

  test('text colours follow the theme', () {
    expect(themes.light.textTheme.titleLarge!.color, AppPalette.light.darkText);
    expect(themes.dark.textTheme.titleLarge!.color, AppPalette.dark.darkText);
  });

  test('lerp lands on each end', () {
    expect(
      AppPalette.light.lerp(AppPalette.dark, 0).background,
      AppPalette.light.background,
    );
    expect(
      AppPalette.light.lerp(AppPalette.dark, 1).background,
      AppPalette.dark.background,
    );
  });
}
