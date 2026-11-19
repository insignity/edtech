import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/my_logger.dart';

/// Remembers which first-time tours the learner has already been through, so
/// each one is shown once per install.
abstract class OnboardingService {
  Future<bool> isSeen(String tour);

  Future<void> markSeen(String tour);

  /// Makes every tour show again.
  Future<void> reset();

  /// Asks the tab screen to open Courses and run its tour right now.
  void requestReplay();

  Stream<void> get onReplay;
}

class OnboardingServiceImpl implements OnboardingService {
  static const _prefix = 'onboarding_seen_';

  // Backs up the stored flags: if storage is unavailable (a native plugin that
  // was not rebuilt yet, a storage error) a tour still shows — once per run —
  // instead of silently never showing at all.
  final Set<String> _seenThisRun = {};
  final _replay = StreamController<void>.broadcast();

  @override
  Stream<void> get onReplay => _replay.stream;

  @override
  void requestReplay() => _replay.add(null);

  @override
  Future<bool> isSeen(String tour) async {
    if (_seenThisRun.contains(tour)) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('$_prefix$tour') ?? false;
    } catch (e) {
      logger.w('Onboarding flags unavailable, using this session only: $e');
      return false;
    }
  }

  @override
  Future<void> markSeen(String tour) async {
    _seenThisRun.add(tour);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_prefix$tour', true);
    } catch (e) {
      logger.w('Could not store that "$tour" was seen: $e');
    }
  }

  @override
  Future<void> reset() async {
    _seenThisRun.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
        await prefs.remove(key);
      }
    } catch (e) {
      logger.w('Could not reset the onboarding flags: $e');
    }
  }
}
