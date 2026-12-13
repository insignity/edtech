import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/continue_target.dart';
import '../../data/lesson_access.dart';
import '../bloc/course_details/course_details_bloc.dart';
import '../widgets/course_progress_bar.dart';
import '../widgets/course_thread.dart';
import '../widgets/up_next_hero.dart';
import '../../models/lesson_model.dart';

@RoutePage()
class CourseDetailsPage extends StatefulWidget {
  final String id;

  const CourseDetailsPage({super.key, @PathParam('id') required this.id});

  @override
  State<CourseDetailsPage> createState() => _CourseDetailsPageState();
}

class _CourseDetailsPageState extends State<CourseDetailsPage> {
  late final bloc = context.read<CourseDetailsBloc>();

  @override
  void initState() {
    bloc.add(CourseDetailsFetch(widget.id));
    super.initState();
  }

  Future<void> _refresh() async {
    bloc.add(CourseDetailsFetch(widget.id, forceRefresh: true));
    await bloc.stream.firstWhere((s) => s is! CourseDetailsLoading);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Lavender throughout, so the cover runs straight into the page.
      backgroundColor: context.palette.primaryLight,
      body: BlocBuilder<CourseDetailsBloc, CourseDetailsState>(
        builder: (context, state) {
          if (state is CourseDetailsLoading || state is CourseDetailsInitial) {
            return Center(
              child: CircularProgressIndicator(color: context.palette.primary),
            );
          }

          if (state is CourseDetailsError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: context.palette.errorText,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.error,
                      style: context.text.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => bloc.add(
                        CourseDetailsFetch(widget.id, forceRefresh: true),
                      ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final loaded = state as CourseDetailsLoaded;
          final course = loaded.course;
          final lessons = loaded.lessons;
          // The same lesson "Continue" on the home screen leads to.
          final upNextId = lessonToContinue(course)?.lessonId;
          final upNextIndex = lessons.indexWhere((l) => l.id == upNextId);
          final upNext =
              upNextIndex >= 0 && isLessonUnlocked(lessons, upNextIndex)
              ? lessons[upNextIndex]
              : null;
          final heroHeight = (MediaQuery.sizeOf(context).height * 0.56).clamp(
            360.0,
            540.0,
          );

          return RefreshIndicator(
            color: context.palette.primary,
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // The next lesson as a story cover; it folds into a lavender bar.
                SliverAppBar(
                  expandedHeight: heroHeight,
                  pinned: true,
                  backgroundColor: context.palette.primaryLight,
                  surfaceTintColor: Colors.transparent,
                  systemOverlayStyle:
                      Theme.of(context).brightness == Brightness.dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark,
                  leading: GestureDetector(
                    onTap: () => context.router.pop(),
                    child: Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: context.palette.surface.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: threadInk(context),
                      ),
                    ),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: UpNextHero(
                      course: course,
                      lesson: upNext,
                      number: upNext == null ? null : upNextIndex + 1,
                      onOpen: upNext == null
                          ? null
                          : () => _openLesson(upNext.id),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.name,
                            style:
                                context.text.headlineSmall! +
                                threadInk(context),
                          ),
                          const SizedBox(height: 16),

                          if (course.progressPercent != null) ...[
                            CourseProgressBar(percent: course.progressPercent!),
                            const SizedBox(height: 16),
                          ],

                          if (course.description != null) ...[
                            Text(
                              'About this course',
                              style: context.text.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              course.description!,
                              style: context.text.bodyLarge,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // The lessons on the thread, its filled node on the one
                // "Continue" opens.
                if (lessons.isNotEmpty) ...[
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
                    sliver: SliverToBoxAdapter(
                      child: ThreadLoop(edgeOffset: 24),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      0,
                      24,
                      48 + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverList.builder(
                      itemCount: lessons.length,
                      itemBuilder: (context, index) {
                        final lesson = lessons[index];
                        final locked = !isLessonUnlocked(lessons, index);
                        return _LessonStop(
                          number: index + 1,
                          lesson: lesson,
                          stop: locked
                              ? ThreadStop.locked
                              : lesson.id == upNext?.id
                              ? ThreadStop.current
                              : lesson.isCompleted
                              ? ThreadStop.done
                              : ThreadStop.upcoming,
                          isLast: index == lessons.length - 1,
                          onTap: () => _openLesson(lesson.id),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openLesson(String lessonId) async {
    await context.router.push(LessonRoute(lessonId: lessonId));
    // Progress may have moved while in the lesson.
    if (mounted) bloc.add(CourseDetailsFetch(widget.id));
  }
}

/// One lesson on the thread: its number and state under its name.
class _LessonStop extends StatelessWidget {
  final int number;
  final LessonModel lesson;
  final ThreadStop stop;
  final bool isLast;
  final VoidCallback onTap;

  const _LessonStop({
    required this.number,
    required this.lesson,
    required this.stop,
    required this.isLast,
    required this.onTap,
  });

  bool get _locked => stop == ThreadStop.locked;

  void _explainLock(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Finish lesson ${number - 1} to unlock this one.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryDeep,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final current = stop == ThreadStop.current;

    final (
      String status,
      Color statusColor,
      IconData? statusIcon,
    ) = switch (stop) {
      ThreadStop.locked => (
        'Finish the previous lesson to unlock',
        palette.grayMuted,
        Icons.lock_rounded,
      ),
      ThreadStop.current => ('Up next', palette.primary, null),
      ThreadStop.done => (
        'Completed',
        palette.successText,
        Icons.check_circle_rounded,
      ),
      ThreadStop.upcoming => ('Not started', palette.gray, null),
    };

    return Semantics(
      button: true,
      enabled: !_locked,
      hint: _locked ? 'Locked. Finish the previous lesson first.' : null,
      child: ThreadRow(
        stop: stop,
        isLast: isLast,
        nodeY: 13,
        gap: 24,
        onTap: _locked ? () => _explainLock(context) : onTap,
        trailing: _locked
            ? null
            : Icon(
                current
                    ? Icons.play_circle_filled_rounded
                    : Icons.play_circle_outline_rounded,
                color: palette.primary,
                size: 28,
              ),
        child: Opacity(
          // Dimmed, not hidden: the learner should see what is coming.
          opacity: _locked ? 0.55 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lesson.name,
                style:
                    context.text.titleMedium!.copyWith(
                      fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                    ) +
                    threadInk(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    'Lesson $number · ',
                    style: context.text.labelSmall! + palette.gray,
                  ),
                  if (statusIcon != null) ...[
                    Icon(
                      statusIcon,
                      key: _locked ? const Key('lesson_lock') : null,
                      size: 13,
                      color: statusColor,
                    ),
                    const SizedBox(width: 3),
                  ],
                  Flexible(
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelSmall!.copyWith(
                        color: statusColor,
                        fontWeight: current ? FontWeight.w700 : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
