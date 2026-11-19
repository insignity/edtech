import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../utils/my_logger.dart';

/// A day-long cache of raw API responses.
///
/// It is only an optimisation: every method swallows its own failures, so a
/// full disk or a corrupt file degrades to "no cache" and never to an error.
abstract class ResponseCache {
  /// The cached JSON for [key] while it is still fresh, otherwise null.
  Future<Object?> read(String key);

  Future<void> write(String key, Object json);

  Future<void> remove(String key);

  /// Drops every entry whose key starts with [prefix].
  Future<void> invalidatePrefix(String prefix);

  Future<void> clear();
}

class FileResponseCache implements ResponseCache {
  final Duration ttl;
  final Future<Directory> Function() _directory;
  final DateTime Function() _now;
  final Map<String, _Entry> _memory = {};
  Directory? _dir;

  FileResponseCache({
    this.ttl = const Duration(days: 1),
    Future<Directory> Function()? directory,
    DateTime Function()? now,
  }) : _directory = directory ?? _defaultDirectory,
       _now = now ?? DateTime.now;

  // The cache directory, not documents: the OS may reclaim it, which is fine.
  static Future<Directory> _defaultDirectory() async =>
      Directory('${(await getApplicationCacheDirectory()).path}/responses');

  Future<Directory> _ensureDir() async {
    final existing = _dir;
    if (existing != null && existing.existsSync()) return existing;
    final dir = await _directory();
    await dir.create(recursive: true);
    return _dir = dir;
  }

  static String _fileName(String key) =>
      key.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  Future<File> _file(String key) async =>
      File('${(await _ensureDir()).path}/${_fileName(key)}.json');

  @override
  Future<Object?> read(String key) async {
    try {
      final entry = _memory[key] ?? await _load(key);
      if (entry == null) return null;

      final age = _now().difference(entry.savedAt);
      // A negative age means the clock moved backwards — don't trust it.
      if (age.isNegative || age >= ttl) {
        await remove(key);
        return null;
      }

      _memory[key] = entry;
      return entry.data;
    } catch (e) {
      logger.w('Cache read failed for $key: $e');
      await remove(key);
      return null;
    }
  }

  Future<_Entry?> _load(String key) async {
    final file = await _file(key);
    if (!file.existsSync()) return null;

    final decoded = jsonDecode(await file.readAsString()) as Map;
    return _Entry(
      savedAt: DateTime.parse(decoded['savedAt'] as String),
      data: decoded['data'] as Object,
    );
  }

  @override
  Future<void> write(String key, Object json) async {
    final entry = _Entry(savedAt: _now(), data: json);
    _memory[key] = entry;
    try {
      final file = await _file(key);
      await file.writeAsString(
        jsonEncode({
          'savedAt': entry.savedAt.toUtc().toIso8601String(),
          'data': json,
        }),
        flush: true,
      );
    } catch (e) {
      logger.w('Cache write failed for $key: $e');
    }
  }

  @override
  Future<void> remove(String key) async {
    _memory.remove(key);
    try {
      final file = await _file(key);
      if (file.existsSync()) await file.delete();
    } catch (e) {
      logger.w('Cache remove failed for $key: $e');
    }
  }

  @override
  Future<void> invalidatePrefix(String prefix) async {
    _memory.removeWhere((key, _) => key.startsWith(prefix));
    try {
      final stem = _fileName(prefix);
      await for (final item in (await _ensureDir()).list()) {
        final name = item.uri.pathSegments.last;
        if (item is File && name.startsWith(stem)) await item.delete();
      }
    } catch (e) {
      logger.w('Cache invalidate failed for $prefix: $e');
    }
  }

  @override
  Future<void> clear() async {
    _memory.clear();
    try {
      final dir = _dir ?? await _directory();
      if (dir.existsSync()) await dir.delete(recursive: true);
      _dir = null;
    } catch (e) {
      logger.w('Cache clear failed: $e');
    }
  }
}

class _Entry {
  final DateTime savedAt;
  final Object data;

  const _Entry({required this.savedAt, required this.data});
}
