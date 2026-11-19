import 'package:edtech/features/nav_bar/widgets/glass_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const items = [
    GlassNavItem(
      label: 'Courses',
      icon: Icons.school_outlined,
      selectedIcon: Icons.school_rounded,
    ),
    GlassNavItem(
      label: 'History',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    GlassNavItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  Future<void> pump(
    WidgetTester tester, {
    required int index,
    required ValueChanged<int> onTap,
    List<GlobalKey>? keys,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          extendBody: true,
          body: const SizedBox.expand(),
          bottomNavigationBar: GlassNavBar(
            currentIndex: index,
            onTap: onTap,
            items: items,
            itemKeys: keys,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the filled icon for the selected tab only', (
    tester,
  ) async {
    await pump(tester, index: 1, onTap: (_) {});

    expect(find.byIcon(Icons.insights_rounded), findsOneWidget);
    expect(find.byIcon(Icons.insights_outlined), findsNothing);
    expect(find.byIcon(Icons.school_outlined), findsOneWidget);
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
  });

  testWidgets('tapping a tab reports its index', (tester) async {
    int? tapped;
    await pump(tester, index: 0, onTap: (i) => tapped = i);

    await tester.tap(find.byIcon(Icons.person_outline_rounded));

    expect(tapped, 2);
  });

  testWidgets('is a compact capsule, not a full-width bar', (tester) async {
    await pump(tester, index: 0, onTap: (_) {});

    final bar = tester.getSize(find.byType(GlassNavBar));
    final capsule = tester.getSize(find.byType(ClipRRect).first);

    expect(capsule.height, GlassNavBar.barHeight);
    expect(capsule.width, lessThan(bar.width / 2));
    expect(bar.height, lessThan(90));
  });

  testWidgets('each tab can carry a key for a tour to point at', (
    tester,
  ) async {
    final keys = List.generate(3, (_) => GlobalKey());
    await pump(tester, index: 0, onTap: (_) {}, keys: keys);

    for (final key in keys) {
      expect(key.currentContext, isNotNull);
    }
  });

  testWidgets('every tab has an accessible label', (tester) async {
    await pump(tester, index: 0, onTap: (_) {});

    expect(find.bySemanticsLabel('Courses'), findsWidgets);
    expect(find.bySemanticsLabel('History'), findsWidgets);
    expect(find.bySemanticsLabel('Profile'), findsWidgets);
  });
}
