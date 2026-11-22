import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/features/courses/ui/bloc/course_details/course_details_bloc.dart';
import 'package:edtech/features/courses/ui/pages/course_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockCourseDetailsBloc
    extends MockBloc<CourseDetailsEvent, CourseDetailsState>
    implements CourseDetailsBloc {}

void main() {
  late _MockCourseDetailsBloc bloc;

  setUpAll(() => registerFallbackValue(CourseDetailsFetch('x')));

  setUp(() => bloc = _MockCourseDetailsBloc());

  Future<void> pumpCourse(WidgetTester tester, List lessons) async {
    whenListen(
      bloc,
      const Stream<CourseDetailsState>.empty(),
      initialState: CourseDetailsLoaded(
        makeCourse(id: 'c1', lessons: List.of(lessons.cast())),
      ),
    );
    tester.view
      ..physicalSize = const Size(390, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<CourseDetailsBloc>.value(
          value: bloc,
          child: const CourseDetailsPage(id: 'c1'),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a fresh course opens only its first lesson', (tester) async {
    await pumpCourse(tester, [
      makeLesson(id: 'l1', name: 'One'),
      makeLesson(id: 'l2', name: 'Two'),
      makeLesson(id: 'l3', name: 'Three'),
    ]);

    // Lesson 1 shows its number; 2 and 3 show a lock instead.
    expect(find.text('1'), findsOneWidget);
    expect(find.byKey(const Key('lesson_lock')), findsNWidgets(2));
    expect(find.text('2'), findsNothing);
    expect(find.text('3'), findsNothing);
    expect(find.text('Finish the previous lesson to unlock'), findsNWidgets(2));
  });

  testWidgets('completing the first unlocks the second and no more', (
    tester,
  ) async {
    await pumpCourse(tester, [
      makeLesson(id: 'l1', name: 'One', isCompleted: true),
      makeLesson(id: 'l2', name: 'Two'),
      makeLesson(id: 'l3', name: 'Three'),
    ]);

    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.byKey(const Key('lesson_lock')), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('tapping a locked lesson explains why and goes nowhere', (
    tester,
  ) async {
    await pumpCourse(tester, [
      makeLesson(id: 'l1', name: 'One'),
      makeLesson(id: 'l2', name: 'Two'),
    ]);

    await tester.tap(find.text('Two'));
    await tester.pump();

    expect(find.text('Finish lesson 1 to unlock this one.'), findsOneWidget);
    // No router in this test: had it tried to open the lesson it would throw.
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a locked lesson is still listed, so the learner sees what is next',
    (tester) async {
      await pumpCourse(tester, [
        makeLesson(id: 'l1', name: 'One'),
        makeLesson(id: 'l2', name: 'Hidden Gem'),
      ]);

      expect(find.text('Hidden Gem'), findsOneWidget);
    },
  );
}
