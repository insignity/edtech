import 'package:dio/dio.dart';
import 'package:edtech/core/api/api_client.dart';
import 'package:edtech/core/services/cache/response_cache.dart';
import 'package:edtech/features/courses/data/courses_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MemoryCache implements ResponseCache {
  final Map<String, Object> store = {};

  @override
  Future<Object?> read(String key) async => store[key];
  @override
  Future<void> write(String key, Object json) async => store[key] = json;
  @override
  Future<void> remove(String key) async => store.remove(key);
  @override
  Future<void> invalidatePrefix(String prefix) async =>
      store.removeWhere((key, _) => key.startsWith(prefix));
  @override
  Future<void> clear() async => store.clear();
}

Response _ok(Object data) => Response(
  requestOptions: RequestOptions(path: '/'),
  statusCode: 200,
  data: data,
);

Map<String, dynamic> _coursesJson(String name) => {
  'count': 1,
  'next': null,
  'previous': null,
  'results': [
    {
      'id': 'course-1',
      'name': name,
      'description': null,
      'preview_url': null,
      'lessons_count': 1,
    },
  ],
};

Map<String, dynamic> _detailJson(String name) => {
  'id': 'course-1',
  'name': name,
  'description': null,
  'preview_url': null,
  'lessons_count': 1,
  'lessons': [
    {
      'id': 'lesson-1',
      'name': 'Lesson',
      'description': null,
      'video': '',
      'preview_url': null,
      'course': 1,
      'owner': 1,
      'is_completed': false,
    },
  ],
};

void main() {
  late _MockApiClient client;
  late _MemoryCache cache;
  late CoursesApi api;

  setUp(() {
    client = _MockApiClient();
    cache = _MemoryCache();
    api = CoursesApi(client, cache);
  });

  test(
    'the second call for courses is served from cache, not the network',
    () async {
      when(
        () => client.get('/courses/'),
      ).thenAnswer((_) async => _ok(_coursesJson('Fresh')));

      final first = await api.getAllCourses();
      final second = await api.getAllCourses();

      expect(first.courses.single.name, 'Fresh');
      expect(second.courses.single.name, 'Fresh');
      verify(() => client.get('/courses/')).called(1);
    },
  );

  test(
    'a course is cached per id, at the path with a trailing slash',
    () async {
      when(
        () => client.get('/courses/course-1/'),
      ).thenAnswer((_) async => _ok(_detailJson('Course')));

      await api.getCourseById('course-1');
      final again = await api.getCourseById('course-1');

      expect(again.lessons.single.id, 'lesson-1');
      verify(() => client.get('/courses/course-1/')).called(1);
    },
  );

  test(
    'forceRefresh goes to the network and replaces the cached copy',
    () async {
      var name = 'Old';
      when(
        () => client.get('/courses/'),
      ).thenAnswer((_) async => _ok(_coursesJson(name)));

      await api.getAllCourses();
      name = 'New';
      final refreshed = await api.getAllCourses(forceRefresh: true);
      final cached = await api.getAllCourses();

      expect(refreshed.courses.single.name, 'New');
      expect(cached.courses.single.name, 'New');
      verify(() => client.get('/courses/')).called(2);
    },
  );

  test(
    'a cached entry that no longer parses is dropped and refetched',
    () async {
      cache.store['courses'] = {'unexpected': 'shape'};
      when(
        () => client.get('/courses/'),
      ).thenAnswer((_) async => _ok(_coursesJson('Fresh')));

      final result = await api.getAllCourses();

      expect(result.courses.single.name, 'Fresh');
      verify(() => client.get('/courses/')).called(1);
      expect(cache.store['courses'], isNotNull);
    },
  );

  test('completing a lesson drops the cached list and courses', () async {
    when(
      () => client.get(any()),
    ).thenAnswer((_) async => _ok(_coursesJson('x')));
    when(
      () => client.post(any()),
    ).thenAnswer((_) async => _ok(<String, dynamic>{}));
    cache.store['courses'] = _coursesJson('x');
    cache.store['courses/course-1'] = _detailJson('x');
    cache.store['unrelated'] = {'keep': true};

    await api.completeLesson('lesson-1');

    expect(cache.store.containsKey('courses'), isFalse);
    expect(cache.store.containsKey('courses/course-1'), isFalse);
    expect(cache.store['unrelated'], {'keep': true});
  });

  test('a failed fetch caches nothing', () async {
    when(() => client.get('/courses/')).thenThrow(ApiException('boom'));

    await expectLater(api.getAllCourses(), throwsA(isA<ApiException>()));

    expect(cache.store, isEmpty);
  });
}
