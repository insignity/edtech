import 'dart:io';

import 'package:edtech/core/services/cache/response_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late DateTime now;

  FileResponseCache newCache() =>
      FileResponseCache(directory: () async => dir, now: () => now);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('response_cache_test');
    now = DateTime.utc(2026, 1, 1, 12);
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('returns what was written', () async {
    final cache = newCache();
    await cache.write('courses', {'count': 1});

    expect(await cache.read('courses'), {'count': 1});
  });

  test('a miss is null', () async {
    expect(await newCache().read('courses'), isNull);
  });

  test(
    'survives an app restart — a fresh instance reads it from disk',
    () async {
      await newCache().write('courses', {'count': 1});

      expect(await newCache().read('courses'), {'count': 1});
    },
  );

  test('is fresh just under a day and gone after it', () async {
    final cache = newCache();
    await cache.write('courses', {'count': 1});

    now = now.add(const Duration(hours: 23, minutes: 59));
    expect(await cache.read('courses'), isNotNull);

    now = now.add(const Duration(minutes: 2));
    expect(await cache.read('courses'), isNull);
    expect(await newCache().read('courses'), isNull);
  });

  test('a clock that moved backwards is not trusted', () async {
    final cache = newCache();
    await cache.write('courses', {'count': 1});

    now = now.subtract(const Duration(days: 2));
    expect(await newCache().read('courses'), isNull);
  });

  test('remove drops one key and leaves the others', () async {
    final cache = newCache();
    await cache.write('courses', {'a': 1});
    await cache.write('courses/abc', {'b': 2});

    await cache.remove('courses');

    expect(await cache.read('courses'), isNull);
    expect(await cache.read('courses/abc'), {'b': 2});
  });

  test('invalidatePrefix drops the list and every course under it', () async {
    final cache = newCache();
    await cache.write('courses', {'a': 1});
    await cache.write('courses/abc', {'b': 2});
    await cache.write('other', {'c': 3});

    await cache.invalidatePrefix('courses');

    expect(await newCache().read('courses'), isNull);
    expect(await newCache().read('courses/abc'), isNull);
    expect(await newCache().read('other'), {'c': 3});
  });

  test('clear empties memory and disk, and the cache keeps working', () async {
    final cache = newCache();
    await cache.write('courses', {'a': 1});

    await cache.clear();

    expect(await cache.read('courses'), isNull);
    expect(await newCache().read('courses'), isNull);

    await cache.write('courses', {'a': 2});
    expect(await newCache().read('courses'), {'a': 2});
  });

  test('a corrupt file is a miss, not an error', () async {
    final cache = newCache();
    await cache.write('courses', {'a': 1});
    File('${dir.path}/courses.json').writeAsStringSync('{ not json');

    expect(await newCache().read('courses'), isNull);
  });
}
