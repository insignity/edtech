import 'package:edtech/features/courses/data/continue_target.dart';
import 'package:edtech/features/courses/models/course_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

CourseModel course(String id, int? progress) => CourseModel(
  id: id,
  name: 'Course $id',
  description: null,
  previewUrl: null,
  lessonsCount: 5,
  lessons: null,
  progressPercent: progress,
);

void main() {
  group('courseInProgress', () {
    test('is the course that is started but not finished', () {
      final result = courseInProgress([
        course('done', 100),
        course('mid', 40),
        course('new', 0),
      ]);

      expect(result?.id, 'mid');
    });

    test('with several under way, the furthest along wins', () {
      final result = courseInProgress([
        course('a', 20),
        course('b', 70),
        course('c', 45),
      ]);

      expect(result?.id, 'b');
    });

    test('a tie goes to the one listed first', () {
      expect(courseInProgress([course('a', 30), course('b', 30)])?.id, 'a');
    });

    test('is null when nothing is under way', () {
      expect(courseInProgress([]), isNull);
      expect(courseInProgress([course('a', 0), course('b', 100)]), isNull);
    });

    test('is null when the backend sends no progress', () {
      expect(courseInProgress([course('a', null)]), isNull);
    });
  });

  group('lessonToContinue', () {
    test('is the lesson after the last one completed', () {
      final target = lessonToContinue(
        makeCourse(
          id: 'c1',
          lessons: [
            makeLesson(id: 'l1', isCompleted: true),
            makeLesson(id: 'l2', name: 'The Fox', isCompleted: true),
            makeLesson(id: 'l3', name: 'The Crow'),
            makeLesson(id: 'l4'),
          ],
        ),
      );

      expect(target?.courseId, 'c1');
      expect(target?.lessonId, 'l3');
      expect(target?.lessonName, 'The Crow');
    });

    test('skipping ahead does not drag it back to the gap', () {
      final target = lessonToContinue(
        makeCourse(
          lessons: [
            makeLesson(id: 'l1', isCompleted: true),
            makeLesson(id: 'l2'),
            makeLesson(id: 'l3', isCompleted: true),
            makeLesson(id: 'l4'),
          ],
        ),
      );

      expect(target?.lessonId, 'l4');
    });

    test('starts at the first lesson when none is done', () {
      final target = lessonToContinue(
        makeCourse(
          lessons: [
            makeLesson(id: 'l1'),
            makeLesson(id: 'l2'),
          ],
        ),
      );

      expect(target?.lessonId, 'l1');
    });

    test('after the last lesson, goes back to a gap if one was left', () {
      final target = lessonToContinue(
        makeCourse(
          lessons: [
            makeLesson(id: 'l1', isCompleted: true),
            makeLesson(id: 'l2'),
            makeLesson(id: 'l3', isCompleted: true),
          ],
        ),
      );

      expect(target?.lessonId, 'l2');
    });

    test('is null when every lesson is done, or there are none', () {
      expect(
        lessonToContinue(makeCourse(lessons: [makeLesson(isCompleted: true)])),
        isNull,
      );
      expect(lessonToContinue(makeCourse()), isNull);
    });
  });
}
