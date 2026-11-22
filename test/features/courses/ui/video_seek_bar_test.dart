import 'package:edtech/features/courses/ui/widgets/video_seek_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatVideoTime', () {
    test('minutes and seconds', () {
      expect(formatVideoTime(Duration.zero), '0:00');
      expect(formatVideoTime(const Duration(seconds: 65)), '1:05');
    });

    test('adds hours past the hour mark', () {
      expect(formatVideoTime(const Duration(seconds: 3725)), '1:02:05');
    });
  });

  group('SeekBar', () {
    const duration = Duration(seconds: 100);
    // 400 wide with 14px padding each side -> track runs from x=14 to x=386.
    const width = 400.0;
    final seeks = <Duration>[];
    var parentSwipes = 0;

    setUp(() {
      seeks.clear();
      parentSwipes = 0;
    });

    Future<void> pump(WidgetTester tester, {Duration dur = duration}) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            // Stands in for the fullscreen page's swipe-to-close.
            body: GestureDetector(
              onHorizontalDragEnd: (_) => parentSwipes++,
              child: Center(
                child: SizedBox(
                  width: width,
                  child: SeekBar(
                    position: const Duration(seconds: 10),
                    duration: dur,
                    onSeek: seeks.add,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Offset barCenter(WidgetTester tester) =>
        tester.getCenter(find.byType(SeekBar));

    testWidgets('tapping jumps to that point', (tester) async {
      await pump(tester);
      final left = tester.getTopLeft(find.byType(SeekBar));

      // The middle of the track.
      await tester.tapAt(Offset(left.dx + 200, barCenter(tester).dy));

      expect(seeks, hasLength(1));
      expect(seeks.single.inMilliseconds, closeTo(50000, 1500));
    });

    testWidgets('a tap past either end clamps to the start or the end', (
      tester,
    ) async {
      await pump(tester);
      final left = tester.getTopLeft(find.byType(SeekBar));
      final y = barCenter(tester).dy;

      await tester.tapAt(Offset(left.dx + 2, y));
      await tester.tapAt(Offset(left.dx + width - 2, y));

      expect(seeks.first, Duration.zero);
      expect(seeks.last, duration);
    });

    testWidgets(
      'dragging seeks once, when the finger lifts, and shows the time',
      (tester) async {
        await pump(tester);
        final left = tester.getTopLeft(find.byType(SeekBar));
        final y = barCenter(tester).dy;

        final gesture = await tester.startGesture(Offset(left.dx + 100, y));
        await gesture.moveTo(Offset(left.dx + 300, y));
        await tester.pump();

        expect(seeks, isEmpty, reason: 'no seek spam while dragging');
        expect(find.textContaining(' / 1:40'), findsOneWidget);

        await gesture.up();
        await tester.pump();

        expect(seeks, hasLength(1));
        expect(seeks.single.inMilliseconds, closeTo(77000, 2000));
        expect(find.textContaining(' / 1:40'), findsNothing);
      },
    );

    testWidgets('dragging the bar does not trigger the parent swipe', (
      tester,
    ) async {
      await pump(tester);
      final left = tester.getTopLeft(find.byType(SeekBar));
      final y = barCenter(tester).dy;

      await tester.dragFrom(Offset(left.dx + 50, y), const Offset(200, 0));
      await tester.pump();

      expect(parentSwipes, 0);
      expect(seeks, hasLength(1));
    });

    testWidgets('does nothing before the video has a duration', (tester) async {
      await pump(tester, dur: Duration.zero);
      final left = tester.getTopLeft(find.byType(SeekBar));

      await tester.tapAt(Offset(left.dx + 200, barCenter(tester).dy));

      expect(seeks, isEmpty);
    });
  });
}
