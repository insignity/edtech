import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/data/continue_target.dart';
import 'package:edtech/features/courses/ui/widgets/continue_button.dart';
import 'package:edtech/features/courses/ui/widgets/course_thread.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:edtech/shared/models/course_level.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/course_model.dart';
import '../bloc/courses/courses_bloc.dart';

@RoutePage()
class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  static const double _sidePadding = 24;

  /// Room the floating button needs: its height, the gap to the navbar below
  /// it, and a little air above.
  static const double _continueSpace = ContinueButton.height + 8 + 8;

  late final bloc = context.read<CoursesBloc>();

  /// Where "Continue" leads, worked out from the learner's progress.
  ContinueTarget? _target;
  bool _opening = false;

  /// Only the newest lookup may set [_target]; a slower, older one must not
  /// overwrite it.
  int _lookup = 0;

  @override
  void initState() {
    bloc.add(CoursesFetchAll());
    super.initState();
    final state = bloc.state;
    if (state is CoursesLoaded) _findTarget(state.courses.courses);
  }

  /// Finds the course in progress and its first unfinished lesson. The details
  /// come from the same cache the course screen uses, so this is usually free.
  Future<void> _findTarget(List<CourseModel> courses) async {
    final lookup = ++_lookup;
    final course = courseInProgress(courses);

    ContinueTarget? target;
    if (course != null) {
      try {
        target = lessonToContinue(
          await sl<CoursesRepository>().getCourseById(course.id),
        );
      } catch (_) {
        // No button is better than a wrong one; it comes back with the next
        // successful load.
      }
    }
    if (mounted && lookup == _lookup) setState(() => _target = target);
  }

  Future<void> _refresh() async {
    bloc.add(CoursesFetchAll(forceRefresh: true));
    await bloc.stream.firstWhere((s) => s is! CoursesLoading);
  }

  Future<void> _continueLearning(ContinueTarget target) async {
    setState(() => _opening = true);
    try {
      // The lesson screen reads its neighbours from the course that was
      // opened last, so the course has to be loaded first. It comes from the
      // day-long cache unless that has run out.
      await sl<CoursesRepository>().getCourseById(target.courseId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              "Couldn't open the lesson. Check your connection.",
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.error,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _opening = false);
    }
    if (!mounted) return;

    await context.router.push(LessonRoute(lessonId: target.lessonId));
    // Progress may have moved while in the lesson.
    if (mounted) bloc.add(CoursesFetchAll());
  }

  /// The course the thread marks as "you are here": the one in progress, or,
  /// before anything is started, the first one not yet finished.
  CourseModel? _currentCourse(List<CourseModel> courses) {
    final inProgress = courseInProgress(courses);
    if (inProgress != null) return inProgress;
    for (final course in courses) {
      if ((course.progressPercent ?? 0) < 100) return course;
    }
    return null;
  }

  ThreadStop _stopOf(CourseModel course, CourseModel? current) {
    if ((course.progressPercent ?? 0) >= 100) return ThreadStop.done;
    if (course.id == current?.id) return ThreadStop.current;
    return ThreadStop.upcoming;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: DecoratedBox(
        // A lavender wash at the top that fades into the plain ground.
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [palette.primaryLight, palette.background],
            stops: const [0.0, 0.8],
          ),
        ),
        child: BlocConsumer<CoursesBloc, CoursesState>(
          listener: (context, state) {
            if (state is CoursesLoaded) _findTarget(state.courses.courses);
          },
          builder: (context, state) => switch (state) {
            CoursesLoading() => Center(
              child: CircularProgressIndicator(color: palette.primary),
            ),
            CoursesError() => _Error(
              message: state.error,
              onRetry: () => bloc.add(CoursesFetchAll(forceRefresh: true)),
            ),
            CoursesLoaded() => _thread(
              context,
              // Easiest first, so a newcomer meets the starting point before
              // the hardest course.
              CourseLevel.sortByLevel(
                state.courses.courses,
                (course) => course.englishLevel,
              ),
            ),
            _ => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }

  Widget _thread(BuildContext context, List<CourseModel> courses) {
    if (courses.isEmpty) return const _Empty();

    final topInset = MediaQuery.paddingOf(context).top;
    // The list scrolls under the glass bar; this keeps its last course
    // reachable above it.
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final point = _target;
    final current = _currentCourse(courses);

    return Stack(
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            color: context.palette.primary,
            edgeOffset: topInset,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                _sidePadding,
                topInset + 16,
                _sidePadding,
                16 + bottomInset + (point == null ? 0 : _continueSpace),
              ),
              children: [
                const _Header(),
                const ThreadLoop(edgeOffset: _sidePadding),
                for (var i = 0; i < courses.length; i++)
                  CourseThreadTile(
                    courses[i],
                    stop: _stopOf(courses[i], current),
                    isLast: i == courses.length - 1,
                  ),
              ],
            ),
          ),
        ),
        if (point != null)
          Positioned(
            left: _sidePadding,
            right: _sidePadding,
            bottom: bottomInset + 8,
            child: ContinueButton(
              lessonName: point.lessonName,
              busy: _opening,
              onPressed: () => _continueLearning(point),
            ),
          ),
      ],
    );
  }
}

/// The wordmark and the big headline with its hand-drawn underline.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final ink = threadInk(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LingLoop',
          style: TextStyle(
            fontFamily: context.text.titleLarge!.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: ink,
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Your next\nchapter.',
          style: context.text.displaySmall!.copyWith(
            fontSize: 42,
            height: 1.02,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: ink,
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.school_outlined, size: 48, color: context.palette.gray),
          const SizedBox(height: 16),
          Text('No courses yet', style: context.text.bodyMedium),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _Error({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: context.palette.gray),
            const SizedBox(height: 16),
            Text(
              message,
              style: context.text.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
