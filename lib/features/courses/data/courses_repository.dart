import 'package:edtech/features/courses/data/services/lessons_store_service.dart';
import 'package:edtech/features/courses/models/courses_model.dart';
import 'package:edtech/features/courses/models/lesson_navigation.dart';

import '../models/course_details_model.dart';
import '../models/lesson_playback_model.dart';
import 'courses_api.dart';

abstract class CoursesRepository {
  /// Served from a day-long cache unless [forceRefresh] is set.
  Future<CoursesModel> getAllCourses({bool forceRefresh = false});

  Future<CourseDetailsModel> getCourseById(
    String courseId, {
    bool forceRefresh = false,
  });

  Future<void> completeLesson(String lessonId);

  LessonNavigation getLessonNavigation(String currentLessonId);

  /// Always hits the network — the URL it returns is short-lived and must
  /// never be reused from a previous call.
  Future<LessonPlaybackModel> getPlayback(String lessonId);
}

class CoursesRepositoryImpl implements CoursesRepository {
  final CoursesApi api;
  final LessonsStoreService lessonsStore;

  CoursesRepositoryImpl(this.api, this.lessonsStore);

  @override
  Future<CoursesModel> getAllCourses({bool forceRefresh = false}) {
    return api.getAllCourses(forceRefresh: forceRefresh);
  }

  @override
  Future<CourseDetailsModel> getCourseById(
    String courseId, {
    bool forceRefresh = false,
  }) async {
    final result = await api.getCourseById(
      courseId,
      forceRefresh: forceRefresh,
    );
    // The course's own lessons are what Previous/Next in the lesson screen
    // walk through — never a list that mixes in other courses.
    lessonsStore.setLessons(result.lessons);
    return result;
  }

  @override
  Future<void> completeLesson(String lessonId) async {
    await api.completeLesson(lessonId);
    lessonsStore.markCompleted(lessonId);
  }

  @override
  LessonNavigation getLessonNavigation(String currentLessonId) {
    return lessonsStore.getLessonNavigation(currentLessonId);
  }

  @override
  Future<LessonPlaybackModel> getPlayback(String lessonId) {
    return api.getPlayback(lessonId);
  }
}
