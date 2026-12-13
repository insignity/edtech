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

    // Lesson 1 is up next; 2 and 3 are locked.
    expect(find.text('Up next'), findsOneWidget);
    expect(find.byKey(const Key('lesson_lock')), findsNWidgets(2));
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

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.byKey(const Key('lesson_lock')), findsOneWidget);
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

  group('up-next cover', () {
    testWidgets('shows the next lesson, with Continue once one is done', (
      tester,
    ) async {
      await pumpCourse(tester, [
        makeLesson(id: 'l1', name: 'One', isCompleted: true),
        makeLesson(id: 'l2', name: 'Two'),
        makeLesson(id: 'l3', name: 'Three'),
      ]);

      expect(find.text('UP NEXT · LESSON 2 OF 3'), findsOneWidget);
      // On the cover and in the list.
      expect(find.text('Two'), findsNWidgets(2));
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('a fresh course offers to start its first lesson', (
      tester,
    ) async {
      await pumpCourse(tester, [
        makeLesson(id: 'l1', name: 'One'),
        makeLesson(id: 'l2', name: 'Two'),
      ]);

      expect(find.text('UP NEXT · LESSON 1 OF 2'), findsOneWidget);
      expect(find.text('Start lesson'), findsOneWidget);
    });

    testWidgets('a finished course shows itself and no button', (tester) async {
      await pumpCourse(tester, [
        makeLesson(id: 'l1', name: 'One', isCompleted: true),
        makeLesson(id: 'l2', name: 'Two', isCompleted: true),
      ]);

      expect(find.text('COURSE COMPLETE'), findsOneWidget);
      expect(find.byKey(const Key('up_next_open')), findsNothing);
    });
  });
}
