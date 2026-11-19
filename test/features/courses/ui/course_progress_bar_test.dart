import 'package:edtech/features/courses/models/course_details_model.dart';
import 'package:edtech/features/courses/models/course_model.dart';
import 'package:edtech/features/courses/ui/widgets/course_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const red = Color(0xFFD64545);
const orange = Color(0xFFE8812F);
const yellow = Color(0xFFE2B52B);
const green = Color(0xFF3FA06A);

void main() {
  group('courseProgressColor', () {
    test('red up to and including 20', () {
      expect(courseProgressColor(0), red);
      expect(courseProgressColor(20), red);
    });

    test('orange from 21 up to and including 40', () {
      expect(courseProgressColor(21), orange);
      expect(courseProgressColor(40), orange);
    });

    test('yellow from 41 up to and including 60', () {
      expect(courseProgressColor(41), yellow);
      expect(courseProgressColor(60), yellow);
    });

    test('green above 60, including the last stretch', () {
      expect(courseProgressColor(61), green);
      expect(courseProgressColor(80), green);
      expect(courseProgressColor(100), green);
    });
  });

  group('CourseProgressBar', () {
    Future<void> pump(WidgetTester tester, int percent) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CourseProgressBar(percent: percent)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the percentage and fills the bar to it', (tester) async {
      await pump(tester, 40);

      expect(find.text('40%'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, closeTo(0.4, 0.001));
      expect(bar.valueColor?.value, orange);
    });

    testWidgets('a started-from-zero course shows 0%', (tester) async {
      await pump(tester, 0);

      expect(find.text('0%'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('99 is still a percentage, not Done', (tester) async {
      await pump(tester, 99);

      expect(find.text('99%'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('100 shows Done instead of a percentage', (tester) async {
      await pump(tester, 100);

      expect(find.text('Done'), findsOneWidget);
      expect(find.text('100%'), findsNothing);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });
  });

  group('progress_percent parsing', () {
    Map<String, dynamic> course(Object? progress) => {
      'id': 'c1',
      'name': 'Course',
      'description': null,
      'preview_url': null,
      'lessons_count': 1,
      'progress_percent': ?progress,
    };

    test('reads the value', () {
      expect(CourseModel.fromJson(course(40)).progressPercent, 40);
    });

    test('is null when the backend does not send it', () {
      expect(CourseModel.fromJson(course(null)).progressPercent, isNull);
    });

    test('a fractional value is rounded and out-of-range values clamped', () {
      expect(parseProgressPercent(33.6), 34);
      expect(parseProgressPercent(140), 100);
      expect(parseProgressPercent(-5), 0);
      expect(parseProgressPercent('40'), isNull);
    });

    test('course details read it too', () {
      final details = CourseDetailsModel.fromJson({
        ...course(60),
        'lessons': <dynamic>[],
      });

      expect(details.progressPercent, 60);
    });
  });
}
