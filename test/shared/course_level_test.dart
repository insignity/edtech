import 'package:edtech/shared/models/course_level.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parse', () {
    test('maps each backend code to its course name', () {
      expect(CourseLevel.parse('intermediate')!.label, 'Foundation');
      expect(CourseLevel.parse('upper-intermediate')!.label, 'Growth');
      expect(CourseLevel.parse('advanced')!.label, 'Fluency');
    });

    test('tolerates underscores, capitals and spaces around the code', () {
      expect(CourseLevel.parse(' Upper_Intermediate '), CourseLevel.growth);
    });

    test('gives null for a missing or unknown code', () {
      expect(CourseLevel.parse(null), isNull);
      expect(CourseLevel.parse('beginner'), isNull);
    });
  });

  group('sortByLevel', () {
    test('puts the easiest first and unknown levels last, in their order', () {
      final sorted = CourseLevel.sortByLevel(
        ['advanced', 'mystery-a', 'intermediate', 'mystery-b', 'upper-intermediate'],
        (code) => code,
      );

      expect(sorted, [
        'intermediate',
        'upper-intermediate',
        'advanced',
        'mystery-a',
        'mystery-b',
      ]);
    });
  });
}
