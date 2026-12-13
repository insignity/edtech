import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

import '../../models/course_details_model.dart';
import '../../models/lesson_model.dart';
import 'course_thread.dart';

/// The top of a course: the lesson to do next as a story cover — its picture
/// fading into the lavender ground, its title in large plum type and one
/// button into it. The same palette as the home screen's thread.
///
/// With every lesson done there is nothing to point at, so the course itself
/// takes the cover and the button goes.
class UpNextHero extends StatelessWidget {
  final CourseDetailsModel course;

  /// The lesson to do next, or null when the course is finished.
  final LessonModel? lesson;

  /// Its place in the course, counted from 1.
  final int? number;

  final VoidCallback? onOpen;

  const UpNextHero({
    super.key,
    required this.course,
    required this.lesson,
    required this.number,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ink = threadInk(context);
    final ground = palette.primaryLight;

    final next = lesson;
    final picture = next?.previewUrl ?? course.previewUrl;
    final started = course.lessons.any((l) => l.isCompleted);

    final label = next == null
        ? 'COURSE COMPLETE'
        : 'UP NEXT · LESSON $number OF ${course.lessons.length}';
    final description = next?.description ?? course.description;

    return ColoredBox(
      color: ground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The picture fills the top and fades into the ground, where the
          // text sits.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: 150,
            child: picture != null
                ? Image.network(
                    picture,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  )
                : const SizedBox.shrink(),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  // A light veil under the status bar keeps it readable.
                  ground.withValues(alpha: 0.7),
                  ground.withValues(alpha: 0),
                  ground.withValues(alpha: 0),
                  ground.withValues(alpha: 0.92),
                  ground,
                ],
                stops: const [0, 0.14, 0.35, 0.6, 0.7],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: palette.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  next?.name ?? course.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink,
                    fontSize: 34,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.gray,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ],
                if (next != null && onOpen != null) ...[
                  const SizedBox(height: 20),
                  _OpenButton(
                    text: started ? 'Continue' : 'Start lesson',
                    onPressed: onOpen!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A full-width plum pill, the same as "Continue" on the home screen.
class _OpenButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const _OpenButton({required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? context.palette.primary
        : AppColors.primaryDeep;

    return Material(
      key: const Key('up_next_open'),
      color: color,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 54,
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                text,
                style: const TextStyle(
                  color: AppColors.onPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.onPrimary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
