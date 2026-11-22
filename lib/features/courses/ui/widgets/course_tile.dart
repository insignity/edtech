import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/courses/models/course_model.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'course_progress_bar.dart';

import '../../../../core/router/app_router.dart';
import '../bloc/courses/courses_bloc.dart';

/// A course card of a fixed [height]: the picture takes whatever the title and
/// progress leave over, so a few cards share one screen without scrolling.
class CourseTile extends StatelessWidget {
  final CourseModel course;
  final double height;

  const CourseTile(this.course, {super.key, required this.height});

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<CoursesBloc>();
    await context.router.push(CourseDetailsRoute(id: course.id));
    // Progress may have moved inside the course; the cache makes this free
    // unless a lesson was completed.
    bloc.add(CoursesFetchAll());
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Material(
        color: context.palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: context.palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: course.previewUrl != null
                    ? Image.network(
                        course.previewUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _imageFallback(context),
                      )
                    : _imageFallback(context),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            course.name,
                            style: context.text.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: context.palette.gray,
                        ),
                      ],
                    ),
                    if (course.progressPercent != null) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: CourseProgressBar(
                          percent: course.progressPercent!,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageFallback(BuildContext context) {
    return Container(
      color: context.palette.primaryLight,
      child: Center(
        child: Icon(Icons.school_rounded, size: 40, color: context.palette.primary),
      ),
    );
  }
}
