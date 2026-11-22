import 'package:edtech/core/services/theme/theme_service.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/profile/ui/widgets/theme_mode_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/themes.dart';

void main() {
  final themes = buildAppThemes();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  // A tiny app that reacts to the service the way the real one does.
  Widget app(ThemeService service) => ValueListenableBuilder<ThemeMode>(
    valueListenable: service,
    builder: (context, mode, _) => MaterialApp(
      theme: themes.light,
      darkTheme: themes.dark,
      themeMode: mode,
      home: Scaffold(body: ThemeModeSelector(service: service)),
    ),
  );

  testWidgets('offers light, dark and system, with the current one chosen', (
    tester,
  ) async {
    final service = ThemeService();
    await tester.pumpWidget(app(service));

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);

    final button = tester.widget<SegmentedButton<ThemeMode>>(
      find.byType(SegmentedButton<ThemeMode>),
    );
    expect(button.selected, {ThemeMode.light});
  });

  testWidgets('tapping Dark switches the whole app to the dark theme', (
    tester,
  ) async {
    final service = ThemeService();
    await tester.pumpWidget(app(service));
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.light,
    );

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(service.value, ThemeMode.dark);
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(context.palette.background, AppPalette.dark.background);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(service.value, ThemeMode.light);
  });
}
