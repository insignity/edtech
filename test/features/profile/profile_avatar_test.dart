import 'package:edtech/features/profile/ui/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAvatar(WidgetTester tester, {String? url}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ProfileAvatar(imageUrl: url, initials: 'AE'),
          ),
        ),
      ),
    );
  }

  testWidgets('with no picture it shows the initials', (tester) async {
    await pumpAvatar(tester);

    expect(find.byKey(const Key('avatar_initials')), findsOneWidget);
    expect(find.text('AE'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('while the picture downloads there is a spinner, not a hole', (
    tester,
  ) async {
    await pumpAvatar(tester, url: 'https://example.com/a.jpg');

    expect(find.byType(Image), findsOneWidget);
    expect(find.byKey(const Key('avatar_loading')), findsOneWidget);
  });

  testWidgets('a picture that cannot be fetched falls back to the initials', (
    tester,
  ) async {
    // flutter_test answers every HTTP request with an error.
    await pumpAvatar(tester, url: 'https://example.com/dead.jpg');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.byKey(const Key('avatar_initials')), findsOneWidget);
    expect(find.byKey(const Key('avatar_loading')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the avatar is round and keeps the size it was given', (
    tester,
  ) async {
    await pumpAvatar(tester);

    final size = tester.getSize(find.byType(ProfileAvatar));
    expect(size, const Size(104, 104));
  });
}
