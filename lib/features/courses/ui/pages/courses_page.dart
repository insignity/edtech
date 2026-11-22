import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/data/continue_target.dart';
import 'package:edtech/features/courses/ui/widgets/continue_button.dart';
import 'package:edtech/features/courses/ui/widgets/course_tile.dart';
import 'package:edtech/shared/extensions/extensions.dart';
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
  /// How many cards fit on the screen at once, with no scrolling.
  static const int _cardsOnScreen = 3;
  static const double _cardGap = 12;

  /// Keeps a card usable on a short screen, and from ballooning on a tall one.
  static const double _minTileHeight = 150;
  static const double _maxTileHeight = 260;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // A muted ground, so the white cards and the white navbar both stand out.
      backgroundColor: context.palette.grayLight,
      // No top inset: the list scrolls all the way up to the screen edge. Its
      // own top padding keeps the first card clear of the status bar at rest.
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: BlocConsumer<CoursesBloc, CoursesState>(
                listener: (context, state) {
                  if (state is CoursesLoaded) {
                    _findTarget(state.courses.courses);
                  }
                },
                builder: (context, state) {
                  if (state is CoursesLoading) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: context.palette.primary,
                      ),
                    );
                  }

                  if (state is CoursesError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 48,
                              color: context.palette.gray,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              state.error,
                              style: context.text.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  bloc.add(CoursesFetchAll(forceRefresh: true)),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (state is CoursesLoaded) {
                    final courses = state.courses.courses;

                    if (courses.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 48,
                              color: context.palette.gray,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No courses yet',
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      );
                    }

                    final topInset = MediaQuery.paddingOf(context).top;
                    // The list scrolls under the glass bar; this keeps its last
                    // card reachable above it.
                    final bottomInset = MediaQuery.paddingOf(context).bottom;

                    return Builder(
                      builder: (context) {
                        final point = _target;
                        final padding = EdgeInsets.fromLTRB(
                          24,
                          topInset + 12,
                          24,
                          16 +
                              bottomInset +
                              (point == null ? 0 : _continueSpace),
                        );

                        return LayoutBuilder(
                          builder: (context, constraints) {
                            // Three cards share the screen; any beyond them scroll.
                            final room =
                                constraints.maxHeight - padding.vertical;
                            final tileHeight =
                                ((room - _cardGap * (_cardsOnScreen - 1)) /
                                        _cardsOnScreen)
                                    .clamp(_minTileHeight, _maxTileHeight);

                            return Stack(
                              children: [
                                Positioned.fill(
                                  child: RefreshIndicator(
                                    color: context.palette.primary,
                                    edgeOffset: topInset,
                                    onRefresh: _refresh,
                                    child: ListView.separated(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: padding,
                                      itemCount: courses.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: _cardGap),
                                      itemBuilder: (context, index) =>
                                          CourseTile(
                                            courses[index],
                                            height: tileHeight,
                                          ),
                                    ),
                                  ),
                                ),
                                if (point != null)
                                  Positioned(
                                    left: 24,
                                    right: 24,
                                    bottom: bottomInset + 8,
                                    child: ContinueButton(
                                      lessonName: point.lessonName,
                                      busy: _opening,
                                      onPressed: () => _continueLearning(point),
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
