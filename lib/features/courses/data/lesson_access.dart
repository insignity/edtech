import '../models/lesson_model.dart';

/// Whether the learner may open `lessons[index]`.
///
/// Lessons open one at a time: the first always, each later one only once the
/// lesson before it is completed. A lesson that is itself already completed
/// stays open — locking away something the learner has done would only be
/// confusing, e.g. after progress made out of order.
bool isLessonUnlocked(List<LessonModel> lessons, int index) {
  if (index <= 0) return true;
  return lessons[index].isCompleted || lessons[index - 1].isCompleted;
}
