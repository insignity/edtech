import 'package:edtech/features/courses/data/courses_api.dart';
import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/data/services/lessons_store_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockCoursesApi extends Mock implements CoursesApi {}

void main() {
  late _MockCoursesApi api;
  late LessonsStoreService store;
  late CoursesRepositoryImpl repository;

  setUp(() {
    api = _MockCoursesApi();
    store = LessonsStoreService();
    repository = CoursesRepositoryImpl(api, store);
    when(() => api.completeLesson(any())).thenAnswer((_) async {});
  });

  group('completeLessonIfNeeded', () {
    test('marks an unfinished lesson done, here and on the server', () async {
      store.setLessons([makeLesson(id: 'l1'), makeLesson(id: 'l2')]);

      await repository.completeLessonIfNeeded('l1');

      verify(() => api.completeLesson('l1')).called(1);
      expect(store.getLessonNavigation('l1').current.isCompleted, isTrue);
    });

    test(
      'does nothing for a lesson already done, so attempt two is free',
      () async {
        store.setLessons([makeLesson(id: 'l1', isCompleted: true)]);

        await repository.completeLessonIfNeeded('l1');

        verifyNever(() => api.completeLesson(any()));
      },
    );

    test('still marks it when no course is loaded, as from History', () async {
      await repository.completeLessonIfNeeded('l1');

      verify(() => api.completeLesson('l1')).called(1);
    });

    test('lets a server failure through for the caller to decide', () async {
      when(() => api.completeLesson(any())).thenThrow(Exception('offline'));

      await expectLater(
        repository.completeLessonIfNeeded('l1'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
