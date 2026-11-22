import '../models/course_details_model.dart';
import '../models/course_model.dart';

/// The lesson "Continue" leads to.
class ContinueTarget {
  final String courseId;
  final String lessonId;
  final String lessonName;

  const ContinueTarget({
    required this.courseId,
    required this.lessonId,
    required this.lessonName,
  });
}

/// The course the learner is part-way through: started but not finished.
///
/// With several in progress the furthest along wins, as the likeliest to be
/// the one they are really on; a tie goes to the one listed first. Null when
/// nothing has been started, or when the backend sends no progress at all.
CourseModel? courseInProgress(List<CourseModel> courses) {
  CourseModel? best;
  for (final course in courses) {
    final progress = course.progressPercent;
    if (progress == null || progress <= 0 || progress >= 100) continue;
    if (best == null || progress > best.progressPercent!) best = course;
  }
  return best;
}

/// The lesson after the furthest one the learner has completed — which, now
/// that a reviewed retelling counts as completing, is the one after the last
/// they got feedback on.
///
/// Walking from the last completed lesson rather than from the top means that
/// skipping ahead does not drag "Continue" back to a gap. If nothing follows
/// the last completed lesson, the first gap before it is used, and null means
/// there is nothing left.
ContinueTarget? lessonToContinue(CourseDetailsModel course) {
  final lessons = course.lessons;
  final lastDone = lessons.lastIndexWhere((lesson) => lesson.isCompleted);

  final index = lastDone + 1 < lessons.length
      ? lastDone + 1
      : lessons.indexWhere((lesson) => !lesson.isCompleted);
  if (index < 0) return null;

  final lesson = lessons[index];
  return ContinueTarget(
    courseId: course.id,
    lessonId: lesson.id,
    lessonName: lesson.name,
  );
}
