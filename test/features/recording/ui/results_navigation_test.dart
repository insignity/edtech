import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/features/recording/models/retelling_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _result = RetellingResult(
  score: 85,
  delta: 3,
  fluency: 80,
  grammar: 85,
  vocabulary: 90,
  wpm: 130,
  feedback: 'Nice work.',
  transcript: 'Once upon a time.',
);

PageInfo _stub(String name, Widget Function(RouteData) build) =>
    PageInfo(name, builder: build);

// The real results page between stand-ins for the screens around it, so the
// stack the learner actually has can be built and inspected.
class _TestRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: _stub('HomeRoute', (_) => const Text('home')),
      path: '/',
      initial: true,
    ),
    AutoRoute(
      page: _stub(CourseDetailsRoute.name, (_) => const Text('course')),
      path: '/courses/:id',
    ),
    AutoRoute(
      page: _stub(
        LessonRoute.name,
        (data) => Text('lesson ${data.argsAs<LessonRouteArgs>().lessonId}'),
      ),
      path: '/lessons/:lessonId',
    ),
    AutoRoute(
      page: _stub('AttemptRoute', (_) => const Text('attempt')),
      path: '/attempts/:id',
    ),
    AutoRoute(page: ResultsRoute.page, path: '/lessons/:lessonId/results'),
  ];
}

void main() {
  late _TestRouter router;

  Future<void> boot(WidgetTester tester) async {
    router = _TestRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router.config()));
    await tester.pumpAndSettle();
  }

  Future<void> show(WidgetTester tester, List<PageRouteInfo> routes) async {
    for (final route in routes) {
      router.push(route);
      await tester.pumpAndSettle();
    }
  }

  ResultsRoute results({String? next}) => ResultsRoute(
    result: _result,
    lessonId: 'l1',
    lessonTitle: 'The Fox',
    nextLessonId: next,
  );

  testWidgets('Next lesson opens the next lesson on top of the course', (
    tester,
  ) async {
    await boot(tester);
    await show(tester, [
      CourseDetailsRoute(id: 'c1'),
      LessonRoute(lessonId: 'l1'),
      results(next: 'l2'),
    ]);

    await tester.tap(find.text('Next lesson'));
    await tester.pumpAndSettle();

    expect(find.text('lesson l2'), findsOneWidget);
    expect(find.text('lesson l1'), findsNothing);

    // Back from the new lesson is the course, not the finished lesson.
    router.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('course'), findsOneWidget);
  });

  testWidgets('on the last lesson, Finish returns to the course', (
    tester,
  ) async {
    await boot(tester);
    await show(tester, [
      CourseDetailsRoute(id: 'c1'),
      LessonRoute(lessonId: 'l1'),
      results(),
    ]);

    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('Next lesson'), findsNothing);

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    expect(find.text('course'), findsOneWidget);
  });

  testWidgets('opened from History, Finish goes back to where it began', (
    tester,
  ) async {
    await boot(tester);
    await show(tester, [PageRouteInfo('AttemptRoute'), results()]);

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });
}
