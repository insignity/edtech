import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/models/course_model.dart';
import 'package:edtech/features/courses/models/courses_model.dart';
import 'package:edtech/features/courses/ui/bloc/courses/courses_bloc.dart';
import 'package:edtech/features/courses/ui/pages/courses_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockCoursesBloc extends MockBloc<CoursesEvent, CoursesState>
    implements CoursesBloc {}

class _MockRepository extends Mock implements CoursesRepository {}

// The real Courses page with a stand-in for the lesson screen, so what the
// button actually sends the router to can be read back.
class _TestRouter extends RootStackRouter {
  final Widget courses;

  _TestRouter(this.courses);

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: PageInfo('CoursesHost', builder: (_) => courses),
      path: '/',
      initial: true,
    ),
    AutoRoute(
      page: PageInfo(
        CourseDetailsRoute.name,
        builder: (_) => const Text('course'),
      ),
      path: '/courses/:id',
    ),
    AutoRoute(
      page: PageInfo(
        LessonRoute.name,
        builder: (data) {
          final args = data.argsAs<LessonRouteArgs>();
          return Text('lesson ${args.lessonId}');
        },
      ),
      path: '/lessons/:lessonId',
    ),
  ];
}

void main() {
  late _MockCoursesBloc bloc;
  late _MockRepository repository;

  setUpAll(() => registerFallbackValue(CoursesFetchAll()));

  setUp(() {
    bloc = _MockCoursesBloc();
    repository = _MockRepository();
    sl.registerSingleton<CoursesRepository>(repository);
    whenListen(
      bloc,
      const Stream<CoursesState>.empty(),
      initialState: CoursesLoaded(CoursesModel(courses: const [], count: 0)),
    );
  });
  tearDown(() => sl.reset());

  Future<void> boot(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // An empty list shows no button, so give it one course to sit above.
    whenListen(
      bloc,
      const Stream<CoursesState>.empty(),
      initialState: CoursesLoaded(
        CoursesModel(
          courses: [
            CourseModel(
              id: 'c1',
              name: 'Course',
              description: null,
              previewUrl: null,
              lessonsCount: 5,
              lessons: null,
              progressPercent: 40,
            ),
          ],
          count: 1,
        ),
      ),
    );

    final router = _TestRouter(
      BlocProvider<CoursesBloc>.value(value: bloc, child: const CoursesPage()),
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router.config()));
    await tester.pumpAndSettle();
  }

  testWidgets('loads the course, then opens the lesson it was left on', (
    tester,
  ) async {
    when(() => repository.getCourseById('c1')).thenAnswer(
      (_) async => makeCourse(
        id: 'c1',
        lessons: [
          makeLesson(id: 'l6', isCompleted: true),
          makeLesson(id: 'l7', name: 'The Fox'),
        ],
      ),
    );
    await boot(tester);

    expect(find.text('The Fox'), findsOneWidget);
    await tester.tap(find.byKey(const Key('continue_button')));
    await tester.pumpAndSettle();

    // Looked up to place the button, and again on the way to the lesson.
    verify(
      () => repository.getCourseById('c1'),
    ).called(greaterThanOrEqualTo(2));
    expect(find.text('lesson l7'), findsOneWidget);
  });

  testWidgets('if the course cannot be loaded it says so and stays put', (
    tester,
  ) async {
    var calls = 0;
    when(() => repository.getCourseById('c1')).thenAnswer((_) async {
      // The first lookup places the button; only the one after the tap fails.
      if (++calls > 1) throw Exception('offline');
      return makeCourse(
        id: 'c1',
        lessons: [makeLesson(id: 'l7', name: 'The Fox')],
      );
    });
    await boot(tester);

    await tester.tap(find.byKey(const Key('continue_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Check your connection'), findsOneWidget);
    expect(find.textContaining('lesson l7'), findsNothing);
    expect(find.byKey(const Key('continue_busy')), findsNothing);
  });
}
