import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/models/course_model.dart';
import 'package:edtech/features/courses/models/courses_model.dart';
import 'package:edtech/features/courses/ui/bloc/courses/courses_bloc.dart';
import 'package:edtech/features/courses/ui/pages/courses_page.dart';
import 'package:edtech/features/courses/ui/widgets/continue_button.dart';
import 'package:edtech/features/courses/ui/widgets/course_thread.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class MockCoursesBloc extends MockBloc<CoursesEvent, CoursesState>
    implements CoursesBloc {}

class MockCoursesRepository extends Mock implements CoursesRepository {}

CourseModel course(int i, {String? name, int? progress}) => CourseModel(
  id: 'c$i',
  name: name ?? 'Course $i',
  description: null,
  previewUrl: null,
  lessonsCount: 5,
  lessons: null,
  progressPercent: progress,
);

void main() {
  late MockCoursesBloc bloc;

  setUpAll(() => registerFallbackValue(CoursesFetchAll()));

  late MockCoursesRepository repository;

  setUp(() {
    bloc = MockCoursesBloc();
    repository = MockCoursesRepository();
    // The page looks a course up to work out where "Continue" leads.
    when(
      () => repository.getCourseById(any()),
    ).thenAnswer((_) async => makeCourse());
    sl.registerSingleton<CoursesRepository>(repository);
  });
  tearDown(() => sl.reset());

  // [bottomBar] stands in for the glass navbar the body extends under.
  Future<void> pumpPage(
    WidgetTester tester,
    List<CourseModel> courses, {
    required Size size,
    double bottomBar = 90,
    Stream<CoursesState>? later,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    whenListen(
      bloc,
      later ?? const Stream<CoursesState>.empty(),
      initialState: CoursesLoaded(
        CoursesModel(courses: courses, count: courses.length),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: EdgeInsets.only(top: 47, bottom: bottomBar),
          ),
          child: BlocProvider<CoursesBloc>.value(
            value: bloc,
            child: const CoursesPage(),
          ),
        ),
      ),
    );
    await tester.pump();
    // The "Continue" lookup finishes a moment after the first frame.
    await tester.pump();
  }

  double maxScroll(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .maxScrollExtent;

  testWidgets('three courses fit one phone screen with no scrolling', (
    tester,
  ) async {
    const size = Size(390, 844);
    await pumpPage(tester, [
      course(1, progress: 40),
      course(2, progress: 0),
      course(3, progress: 100),
    ], size: size);

    expect(
      find.byType(CourseThreadTile, skipOffstage: false),
      findsNWidgets(3),
    );
    expect(maxScroll(tester), 0);

    // The last card ends above the navbar, not under it.
    final bottom = tester.getBottomLeft(find.byType(CourseThreadTile).last).dy;
    expect(bottom, lessThanOrEqualTo(size.height - 90));
  });

  testWidgets('a small screen keeps every card usable and stops overflowing', (
    tester,
  ) async {
    await pumpPage(
      tester,
      [
        course(
          1,
          name: 'An extremely long course name that cannot possibly fit',
          progress: 100,
        ),
        course(2, progress: 55),
        course(3),
      ],
      size: const Size(320, 568),
      bottomBar: 70,
    );

    // A RenderFlex overflow would have failed the test by now.
    expect(tester.takeException(), isNull);
    // Every course is on the thread, the long name wrapped rather than lost.
    expect(
      find.byType(CourseThreadTile, skipOffstage: false),
      findsNWidgets(3),
    );
    expect(
      find.textContaining('An extremely long course name'),
      findsOneWidget,
    );
  });

  testWidgets('more than three courses scroll', (tester) async {
    await pumpPage(tester, [
      for (var i = 1; i <= 9; i++) course(i, progress: 10 * i),
    ], size: const Size(390, 844));

    expect(maxScroll(tester), greaterThan(0));
  });

  group('Continue button', () {
    CourseModel inProgress(int i, int progress) =>
        course(i, progress: progress);

    void course2HasUnfinishedLesson() {
      when(() => repository.getCourseById('c2')).thenAnswer(
        (_) async => makeCourse(
          id: 'c2',
          lessons: [
            makeLesson(id: 'l1', isCompleted: true),
            makeLesson(id: 'l2', name: 'The Fox and the Crow'),
          ],
        ),
      );
    }

    testWidgets('is absent when nothing has been started', (tester) async {
      await pumpPage(tester, [
        inProgress(1, 0),
        inProgress(2, 100),
      ], size: const Size(390, 844));

      expect(find.byKey(const Key('continue_button')), findsNothing);
    });

    testWidgets(
      'leads to the first unfinished lesson of the course in progress',
      (tester) async {
        course2HasUnfinishedLesson();
        const size = Size(390, 844);
        await pumpPage(tester, [
          inProgress(1, 100),
          inProgress(2, 40),
          inProgress(3, 0),
        ], size: size);

        expect(find.text('Continue'), findsOneWidget);
        expect(find.text('The Fox and the Crow'), findsOneWidget);
        verify(() => repository.getCourseById('c2')).called(1);

        final button = tester.getRect(find.byKey(const Key('continue_button')));
        expect(button.bottom, lessThanOrEqualTo(size.height - 90));
        expect(button.height, ContinueButton.height);
      },
    );

    testWidgets('three courses still fit, and none is hidden behind it', (
      tester,
    ) async {
      course2HasUnfinishedLesson();
      await pumpPage(tester, [
        inProgress(1, 100),
        inProgress(2, 50),
        inProgress(3, 10),
      ], size: const Size(390, 844));

      expect(maxScroll(tester), 0);
      final lastCard = tester.getRect(find.byType(CourseThreadTile).last);
      final button = tester.getRect(find.byKey(const Key('continue_button')));
      expect(lastCard.bottom, lessThanOrEqualTo(button.top));
    });

    testWidgets('goes away once the course is finished', (tester) async {
      course2HasUnfinishedLesson();
      final states = StreamController<CoursesState>();
      addTearDown(states.close);
      await pumpPage(
        tester,
        [inProgress(1, 100), inProgress(2, 40)],
        size: const Size(390, 844),
        later: states.stream,
      );
      expect(find.byKey(const Key('continue_button')), findsOneWidget);

      states.add(
        CoursesLoaded(
          CoursesModel(
            courses: [inProgress(1, 100), inProgress(2, 100)],
            count: 2,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('continue_button')), findsNothing);
    });

    testWidgets('a failed lookup leaves no button rather than a wrong one', (
      tester,
    ) async {
      when(
        () => repository.getCourseById(any()),
      ).thenThrow(Exception('offline'));
      await pumpPage(tester, [inProgress(1, 40)], size: const Size(390, 844));

      expect(find.byKey(const Key('continue_button')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
