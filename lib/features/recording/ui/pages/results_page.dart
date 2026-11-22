import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

import '../../../../shared/extensions/extensions.dart';
import '../../models/retelling_result.dart';
import '../widgets/retelling_result_view.dart';

@RoutePage()
class ResultsPage extends StatelessWidget {
  final RetellingResult result;
  final String lessonId;
  final String lessonTitle;

  /// The next lesson of the course, when there is one and the learner came
  /// from it. Null after a visit from History, where no course is in play.
  final String? nextLessonId;

  const ResultsPage({
    super.key,
    required this.result,
    required this.lessonId,
    this.lessonTitle = 'Retelling',
    this.nextLessonId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Column(
          children: [
            _Header(lessonTitle: lessonTitle),
            Expanded(child: RetellingResultView(result: result)),
            _Actions(
              lessonId: lessonId,
              lessonTitle: lessonTitle,
              nextLessonId: nextLessonId,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String lessonTitle;

  const _Header({required this.lessonTitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.palette.grayLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.router.maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: context.palette.darkText,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Results', style: context.text.titleLarge),
                Text(
                  lessonTitle,
                  style: context.text.labelMedium! + context.palette.gray,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final String lessonId;
  final String lessonTitle;
  final String? nextLessonId;

  const _Actions({
    required this.lessonId,
    required this.lessonTitle,
    required this.nextLessonId,
  });

  /// Back to the course the learner came from — or to the very first screen
  /// when there is no course behind this one (opened from History).
  static bool _isCourseOrRoot(Route<dynamic> route) =>
      route.isFirst || route.settings.name == CourseDetailsRoute.name;

  void _next(BuildContext context) {
    final router = context.router;
    final next = nextLessonId;

    router.popUntil(_isCourseOrRoot);
    // Pushed on top of the course, so Back from the new lesson returns to the
    // course rather than to the lesson that was just finished.
    if (next != null) router.push(LessonRoute(lessonId: next));
  }

  @override
  Widget build(BuildContext context) {
    final hasNext = nextLessonId != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.palette.grayLight)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              // Replace so Back from a fresh take does not land on stale results.
              onPressed: () => context.router.replace(
                RecordingRoute(
                  lessonId: lessonId,
                  lessonTitle: lessonTitle,
                  nextLessonId: nextLessonId,
                ),
              ),
              child: const Text('Try again'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _next(context),
              child: Text(hasNext ? 'Next lesson' : 'Finish'),
            ),
          ),
        ],
      ),
    );
  }
}
