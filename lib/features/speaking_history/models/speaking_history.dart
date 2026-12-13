import 'package:edtech/core/utils/types.dart';
import 'package:edtech/features/recording/models/speaking_attempt.dart';

/// One lesson the learner has spoken on, with every attempt they made at it.
class SpeakingHistoryLesson {
  final String id;
  final String title;
  final String? level;
  final DateTime? latestAttemptAt;

  /// Newest first, as the backend returns them.
  final List<SpeakingAttemptSummary> attempts;

  const SpeakingHistoryLesson({
    required this.id,
    required this.title,
    required this.level,
    required this.latestAttemptAt,
    required this.attempts,
  });

  /// Failed attempts are left out: a recording the server could not process —
  /// a muted microphone, say — is not part of the learner's progress.
  factory SpeakingHistoryLesson.fromJson(Json json) {
    final attempts = (json['attempts'] as List<dynamic>? ?? [])
        .map((item) => SpeakingAttemptSummary.fromJson(item as Json))
        .where((attempt) => attempt.status != SpeakingAttemptStatus.failed)
        .toList();

    return SpeakingHistoryLesson(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      level: json['level'] as String?,
      // The backend's date may belong to a failed attempt that is now hidden;
      // the newest one still shown is the honest answer.
      latestAttemptAt:
          (attempts.isEmpty ? null : attempts.first.createdAt) ??
          DateTime.tryParse(json['latest_attempt_at'] as String? ?? ''),
      attempts: attempts,
    );
  }

  @override
  String toString() =>
      'SpeakingHistoryLesson(id: $id, title: $title, attempts: ${attempts.length})';

  /// The best score across graded attempts, or null while none has finished.
  int? get bestScore {
    int? best;
    for (final attempt in attempts) {
      final score = attempt.overallScore;
      if (score != null && (best == null || score > best)) best = score;
    }
    return best;
  }

  /// Score of the most recent graded attempt — the list is newest first, so the
  /// first one carrying a score is the latest verdict.
  int? get latestScore {
    for (final attempt in attempts) {
      if (attempt.overallScore != null) return attempt.overallScore;
    }
    return null;
  }

  /// How much the latest graded attempt moved against the one before it.
  /// Null unless there are two graded attempts to compare.
  int? get scoreDelta {
    final graded = attempts
        .where((attempt) => attempt.overallScore != null)
        .toList();
    if (graded.length < 2) return null;
    return graded[0].overallScore! - graded[1].overallScore!;
  }
}

bool _onlyFailures(Json lesson) {
  final attempts = lesson['attempts'] as List<dynamic>? ?? [];
  return attempts.isNotEmpty &&
      attempts.every((attempt) => (attempt as Json)['status'] == 'failed');
}

/// One page of [SpeakingHistoryLesson]s from `/me/speaking-history/`.
class SpeakingHistoryModel {
  final int count;
  final String? next;
  final String? previous;
  final List<SpeakingHistoryLesson> lessons;

  const SpeakingHistoryModel({
    required this.count,
    required this.lessons,
    this.next,
    this.previous,
  });

  factory SpeakingHistoryModel.fromJson(Json json) => SpeakingHistoryModel(
    count: json['count'] as int? ?? 0,
    next: json['next'] as String?,
    previous: json['previous'] as String?,
    // A lesson whose every attempt failed has nothing left to show; one the
    // backend sent with no attempts at all is kept as it came.
    lessons: [
      for (final item in json['results'] as List<dynamic>? ?? [])
        if (!_onlyFailures(item as Json)) SpeakingHistoryLesson.fromJson(item),
    ],
  );

  bool get hasMore => next != null;

  @override
  String toString() => 'SpeakingHistoryModel(count: $count, fetched: ${lessons.length})';
}
