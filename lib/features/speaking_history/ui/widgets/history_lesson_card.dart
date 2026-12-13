import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/recording/models/retelling_result.dart';
import 'package:edtech/features/recording/models/speaking_attempt.dart';
import 'package:edtech/features/recording/ui/widgets/score_band_colors.dart';
import 'package:edtech/features/speaking_history/models/speaking_history.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:edtech/shared/models/course_level.dart';
import 'package:flutter/material.dart';

/// One lesson in the history list, collapsed to its headline result and
/// expandable into the individual attempts behind it.
class HistoryLessonCard extends StatefulWidget {
  final SpeakingHistoryLesson lesson;

  const HistoryLessonCard(this.lesson, {super.key});

  @override
  State<HistoryLessonCard> createState() => _HistoryLessonCardState();
}

class _HistoryLessonCardState extends State<HistoryLessonCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final palette = context.palette;
    final canExpand = lesson.attempts.isNotEmpty;

    final meta = [
      '${lesson.attempts.length} '
          '${lesson.attempts.length == 1 ? 'attempt' : 'attempts'}',
      if (lesson.latestAttemptAt != null)
        formatHistoryDate(lesson.latestAttemptAt!),
    ].join(' · ');

    const radius = BorderRadius.all(Radius.circular(20));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      // The card is its own Material, so the press ripple is drawn on it and
      // clipped to its rounded corners — not on the page behind, as a square.
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: canExpand
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                child: Row(
                  children: [
                    _ScoreRing(score: lesson.bestScore),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.title,
                            style: context.text.titleMedium!.weight(
                              FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (lesson.level != null &&
                                  lesson.level!.isNotEmpty)
                                _LevelPill(text: _levelLabel(lesson.level!)),
                              Text(
                                meta,
                                style: context.text.labelMedium! + palette.gray,
                              ),
                              if (lesson.scoreDelta case final delta?
                                  when delta != 0)
                                _Trend(delta: delta),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (canExpand) ...[
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: palette.gray,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 180),
              crossFadeState: _expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Container(
                color: palette.grayLight,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < lesson.attempts.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _AttemptRow(
                          attempt: lesson.attempts[index],
                          lessonId: lesson.id,
                          lessonTitle: lesson.title,
                          delta: _deltaAt(lesson.attempts, index),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Score change between the attempt at [index] and the graded one before it.
///
/// The list runs newest first, so "before" means further down it. Null when
/// either side has no score — there is then nothing honest to show.
int? _deltaAt(List<SpeakingAttemptSummary> attempts, int index) {
  final current = attempts[index].overallScore;
  if (current == null) return null;

  for (var next = index + 1; next < attempts.length; next++) {
    final previous = attempts[next].overallScore;
    if (previous != null) return current - previous;
  }
  return null;
}

class _AttemptRow extends StatelessWidget {
  final SpeakingAttemptSummary attempt;
  final String lessonId;
  final String lessonTitle;
  final int? delta;

  const _AttemptRow({
    required this.attempt,
    required this.lessonId,
    required this.lessonTitle,
    required this.delta,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final score = attempt.overallScore;

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Only a graded attempt has a breakdown to open.
        onTap: score != null
            ? () => context.router.push(
                AttemptDetailsRoute(
                  attemptId: attempt.id,
                  lessonId: lessonId,
                  lessonTitle: lessonTitle,
                  attemptAt: attempt.createdAt,
                  delta: delta,
                ),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attempt.createdAt != null
                          ? formatHistoryDateTime(attempt.createdAt!)
                          : 'Attempt',
                      style: context.text.bodyMedium!.weight(FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      score != null
                          ? [
                              formatAttemptDuration(attempt.durationSeconds),
                              if (attempt.wordsPerMinute != null)
                                '${attempt.wordsPerMinute!.round()} wpm',
                            ].join(' · ')
                          : _statusLabel(attempt.status),
                      style: context.text.labelMedium! + palette.gray,
                    ),
                  ],
                ),
              ),
              if (score != null) ...[
                _ScorePill(score: score),
                Icon(Icons.chevron_right_rounded, color: palette.grayMuted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The headline: the best graded result for the lesson as a filled ring. One
/// weak try after a good one should not make the lesson look worse than it
/// went.
class _ScoreRing extends StatelessWidget {
  final int? score;

  const _ScoreRing({required this.score});

  static const double _size = 56;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final value = score;
    final color = value == null
        ? palette.grayMuted
        : bandColor(context, ScoreBand.of(value));

    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: value == null ? 0 : (value / 100).clamp(0.0, 1.0),
            strokeWidth: 5,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: palette.grayLight,
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value == null ? '—' : '$value',
                  style:
                      context.text.titleMedium!
                          .weight(FontWeight.w800)
                          .copyWith(
                            height: 1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ) +
                      color,
                ),
                Text(
                  value == null ? 'no score' : 'best',
                  style: TextStyle(
                    fontSize: 9,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: palette.gray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How the latest graded attempt moved against the one before it.
class _Trend extends StatelessWidget {
  final int delta;

  const _Trend({required this.delta});

  @override
  Widget build(BuildContext context) {
    final up = delta > 0;
    final color = up ? context.palette.successText : context.palette.errorText;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 2),
        Text(
          '${delta.abs()}',
          style: context.text.labelMedium!.weight(FontWeight.w700) + color,
        ),
      ],
    );
  }
}

class _ScorePill extends StatelessWidget {
  final int score;

  const _ScorePill({required this.score});

  @override
  Widget build(BuildContext context) {
    final band = ScoreBand.of(score);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bandBackground(context, band),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$score',
        style:
            context.text.labelLarge!
                .weight(FontWeight.w800)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]) +
            bandColor(context, band),
      ),
    );
  }
}

class _LevelPill extends StatelessWidget {
  final String text;

  const _LevelPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.palette.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style:
            context.text.labelSmall!.weight(FontWeight.w700) +
            context.palette.onPrimaryLight,
      ),
    );
  }
}

String _statusLabel(SpeakingAttemptStatus status) => switch (status) {
  SpeakingAttemptStatus.failed => 'Processing failed',
  SpeakingAttemptStatus.completed => 'No score',
  _ => 'Still processing…',
};

/// The course name for a known level, so History and the course list agree;
/// an unknown code is still shown, as `upper-intermediate` → `Upper
/// intermediate`.
String _levelLabel(String level) {
  final known = CourseLevel.parse(level);
  if (known != null) return known.label;
  final spaced = level.replaceAll('-', ' ').replaceAll('_', ' ');
  if (spaced.isEmpty) return spaced;
  return spaced[0].toUpperCase() + spaced.substring(1);
}

String formatAttemptDuration(double? seconds) {
  if (seconds == null) return '—';
  final total = seconds.round();
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

/// `2 Aug 2026`, dropping the year while it is the current one.
///
/// Written out by hand: `intl` is not a dependency and one date format does not
/// justify adding it.
String formatHistoryDate(DateTime utc) {
  final date = utc.toLocal();
  final now = DateTime.now();
  final label = '${date.day} ${_months[date.month - 1]}';
  return date.year == now.year ? label : '$label ${date.year}';
}

String formatHistoryDateTime(DateTime utc) {
  final date = utc.toLocal();
  final time =
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
  return '${formatHistoryDate(utc)}, $time';
}

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
