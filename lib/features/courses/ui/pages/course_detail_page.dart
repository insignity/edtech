import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/lesson_access.dart';
import '../bloc/course_details/course_details_bloc.dart';
import '../widgets/course_progress_bar.dart';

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
      backgroundColor: context.palette.background,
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

          return RefreshIndicator(
            color: context.palette.primary,
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // App bar with image
                SliverAppBar(
                  expandedHeight: 240,
                  pinned: true,
                  backgroundColor: context.palette.surface,
                  leading: GestureDetector(
                    onTap: () => context.router.pop(),
                    child: Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: context.palette.surface,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: context.palette.darkText,
                      ),
                    ),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: course.previewUrl != null
                        ? Image.network(
                            course.previewUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _imageFallback(),
                          )
                        : _imageFallback(),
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
                          Text(course.name, style: context.text.headlineSmall),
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

                // Lesson tiles
                if (lessons.isNotEmpty)
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final lesson = lessons[index];
                      final isLast = index == lessons.length - 1;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          0,
                          24,
                          isLast ? 80 : 8,
                        ),
                        child: _LessonTile(
                          number: index + 1,
                          lesson: lesson,
                          locked: !isLessonUnlocked(lessons, index),
                          onTap: () async {
                            await context.router.push(
                              LessonRoute(lessonId: lesson.id),
                            );
                            // Progress may have moved while in the lesson.
                            if (mounted)
                              bloc.add(CourseDetailsFetch(widget.id));
                          },
                        ),
                      );
                    }, childCount: lessons.length),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: context.palette.primaryLight,
      child: Center(
        child: Icon(Icons.school_rounded, size: 64, color: context.palette.primary),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final int number;
  final dynamic lesson;
  final VoidCallback onTap;

  /// The lesson before it is not done yet.
  final bool locked;

  const _LessonTile({
    required this.number,
    required this.lesson,
    required this.onTap,
    required this.locked,
  });

  void _explainLock(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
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

    return Semantics(
      button: true,
      enabled: !locked,
      hint: locked ? 'Locked. Finish the previous lesson first.' : null,
      child: InkWell(
        onTap: locked ? () => _explainLock(context) : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Opacity(
          // Dimmed, not hidden: the learner should see what is coming.
          opacity: locked ? 0.55 : 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: palette.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: locked
                        ? Icon(
                            Icons.lock_rounded,
                            key: const Key('lesson_lock'),
                            size: 18,
                            color: palette.primary,
                          )
                        : Text(
                            '$number',
                            style: context.text.labelLarge!.copyWith(
                              color: palette.primary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.name as String,
                        style: context.text.bodyLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (locked) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Finish the previous lesson to unlock',
                          style: context.text.labelSmall,
                        ),
                      ] else if (lesson.isCompleted as bool) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: palette.successText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Completed',
                              style: context.text.labelSmall!.copyWith(
                                color: palette.successText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  locked
                      ? Icons.lock_outline_rounded
                      : Icons.play_circle_outline_rounded,
                  color: locked ? palette.grayMuted : palette.primary,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
