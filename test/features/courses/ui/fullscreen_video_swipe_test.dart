import 'package:edtech/features/courses/ui/pages/lesson_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';

void main() {
  late VideoPlayerController controller;

  setUp(() {
    controller = VideoPlayerController.networkUrl(
      Uri.parse('https://example.com/lesson.mp4'),
    );
  });

  Future<void> openFullscreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FullscreenVideoPage(controller: controller),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenVideoPage), findsOneWidget);
  }

  testWidgets('a left-to-right swipe closes the fullscreen video', (
    tester,
  ) async {
    await openFullscreen(tester);

    await tester.fling(
      find.byType(FullscreenVideoPage),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.byType(FullscreenVideoPage), findsNothing);
  });

  testWidgets('a right-to-left swipe does not close it', (tester) async {
    await openFullscreen(tester);

    await tester.fling(
      find.byType(FullscreenVideoPage),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.byType(FullscreenVideoPage), findsOneWidget);
  });

  testWidgets('a slow drag does not close it', (tester) async {
    await openFullscreen(tester);

    await tester.drag(find.byType(FullscreenVideoPage), const Offset(300, 0));
    await tester.pumpAndSettle();

    expect(find.byType(FullscreenVideoPage), findsOneWidget);
  });
}
