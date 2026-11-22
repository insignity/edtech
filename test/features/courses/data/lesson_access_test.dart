import 'package:edtech/features/courses/data/lesson_access.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

void main() {
  test('the first lesson is always open', () {
    final lessons = [makeLesson(id: 'l1'), makeLesson(id: 'l2')];

    expect(isLessonUnlocked(lessons, 0), isTrue);
  });

  test('a lesson opens only once the one before it is completed', () {
    final lessons = [
      makeLesson(id: 'l1', isCompleted: true),
      makeLesson(id: 'l2'),
      makeLesson(id: 'l3'),
    ];

    expect(isLessonUnlocked(lessons, 1), isTrue);
    expect(isLessonUnlocked(lessons, 2), isFalse);
  });

  test('with nothing done, only the first is open', () {
    final lessons = [for (var i = 1; i <= 4; i++) makeLesson(id: 'l$i')];

    expect(
      [for (var i = 0; i < 4; i++) isLessonUnlocked(lessons, i)],
      [true, false, false, false],
    );
  });

  test('a lesson already completed stays open, even out of order', () {
    final lessons = [
      makeLesson(id: 'l1'),
      makeLesson(id: 'l2'),
      makeLesson(id: 'l3', isCompleted: true),
    ];

    expect(isLessonUnlocked(lessons, 1), isFalse);
    expect(isLessonUnlocked(lessons, 2), isTrue);
  });

  test('finishing a lesson unlocks exactly the next one', () {
    final before = [
      makeLesson(id: 'l1'),
      makeLesson(id: 'l2'),
      makeLesson(id: 'l3'),
    ];
    final after = [
      makeLesson(id: 'l1', isCompleted: true),
      makeLesson(id: 'l2'),
      makeLesson(id: 'l3'),
    ];

    expect(isLessonUnlocked(before, 1), isFalse);
    expect(isLessonUnlocked(after, 1), isTrue);
    expect(isLessonUnlocked(after, 2), isFalse);
  });
}
