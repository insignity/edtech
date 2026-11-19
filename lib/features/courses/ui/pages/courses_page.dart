import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/courses/ui/widgets/course_tile.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/courses/courses_bloc.dart';

@RoutePage()
class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  late final bloc = context.read<CoursesBloc>();

  @override
  void initState() {
    bloc.add(CoursesFetchAll());
    super.initState();
  }

  Future<void> _refresh() async {
    bloc.add(CoursesFetchAll(forceRefresh: true));
    await bloc.stream.firstWhere((s) => s is! CoursesLoading);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // A muted ground, so the white cards and the white navbar both stand out.
      backgroundColor: AppColors.grayLight,
      // No top inset: the list scrolls all the way up to the screen edge. Its
      // own top padding keeps the first card clear of the status bar at rest.
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: BlocBuilder<CoursesBloc, CoursesState>(
                builder: (context, state) {
                  if (state is CoursesLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    );
                  }

                  if (state is CoursesError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.gray),
                            const SizedBox(height: 16),
                            Text(state.error, style: context.text.bodyMedium, textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: () => bloc.add(CoursesFetchAll(forceRefresh: true)),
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
                            const Icon(Icons.school_outlined, size: 48, color: AppColors.gray),
                            const SizedBox(height: 16),
                            Text('No courses yet', style: context.text.bodyMedium),
                          ],
                        ),
                      );
                    }

                    final topInset = MediaQuery.paddingOf(context).top;
                    // The list scrolls under the glass bar; this keeps its last
                    // card reachable above it.
                    final bottomInset = MediaQuery.paddingOf(context).bottom;

                    return RefreshIndicator(
                      color: AppColors.primary,
                      edgeOffset: topInset,
                      onRefresh: _refresh,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(24, topInset + 12, 24, 24 + bottomInset),
                        itemCount: courses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => CourseTile(courses[index]),
                      ),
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
