import 'package:edtech/core/services/cache/response_cache.dart';
import 'package:edtech/core/utils/types.dart';

import '../../../core/api/api_client.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/my_logger.dart';
import '../models/course_details_model.dart';
import '../models/courses_model.dart';
import '../models/lesson_playback_model.dart';

class CoursesApi {
  /// Everything under this prefix goes stale together when progress changes.
  static const _cachePrefix = 'courses';

  final ApiClient api;
  final ResponseCache cache;

  CoursesApi(this.api, this.cache);

  Future<CoursesModel> getAllCourses({bool forceRefresh = false}) async {
    return guard<CoursesModel>(() async {
      final result = await _cached(
        key: _cachePrefix,
        path: '/courses/',
        parse: CoursesModel.fromJson,
        forceRefresh: forceRefresh,
      );
      logger.i('-> $result');
      return result;
    });
  }

  Future<CourseDetailsModel> getCourseById(
    String courseId, {
    bool forceRefresh = false,
  }) async {
    return guard<CourseDetailsModel>(() async {
      final result = await _cached(
        key: '$_cachePrefix/$courseId',
        path: '/courses/$courseId/',
        parse: CourseDetailsModel.fromJson,
        forceRefresh: forceRefresh,
      );
      logger.i('-> $result');
      return result;
    });
  }

  /// Serves a day-old response from [cache] when there is one, otherwise
  /// fetches and stores it. A cached entry that no longer parses — the app
  /// was updated and the model changed — is dropped and refetched.
  Future<T> _cached<T>({
    required String key,
    required String path,
    required T Function(Json json) parse,
    required bool forceRefresh,
  }) async {
    if (!forceRefresh) {
      final hit = await cache.read(key);
      if (hit is Json) {
        try {
          final result = parse(hit);
          logger.i('cache hit: $key');
          return result;
        } catch (e) {
          logger.w('Cached $key no longer parses, refetching: $e');
          await cache.remove(key);
        }
      }
    }

    final response = await api.get(path);
    final json = response.data as Json;
    final result = parse(json);
    await cache.write(key, json);
    return result;
  }

  /// Must be called fresh every time a lesson's video is opened — the signed
  /// URL it returns expires (900s by default) and is never cached or reused.
  Future<LessonPlaybackModel> getPlayback(String lessonId) async {
    return guard<LessonPlaybackModel>(() async {
      final response = await api.get('/lessons/$lessonId/playback/');
      final result = LessonPlaybackModel.fromJson(response.data as Json);
      logger.i('-> $result');
      return result;
    });
  }

  Future<void> completeLesson(String lessonId) async {
    return guard<void>(() async {
      await api.post('/lessons/$lessonId/complete/');
      // is_completed on the lesson and finished on the course just changed.
      await cache.invalidatePrefix(_cachePrefix);
    });
  }
}
