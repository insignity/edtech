import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

/// A course's progress as a lavender bar with its percentage, or a "Done"
/// badge once it reaches 100.
///
/// One brand colour at every stage: a course just started is a beginning, not
/// a bad result, so it is not painted red.
class CourseProgressBar extends StatelessWidget {
  final int percent;

  const CourseProgressBar({super.key, required this.percent});

  bool get isDone => percent >= 100;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final value = percent.clamp(0, 100);

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value / 100),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, fraction, _) => LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: palette.primarySoft.withValues(alpha: 0.6),
                valueColor: AlwaysStoppedAnimation(palette.primary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        if (isDone)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: palette.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 14, color: Colors.white),
                SizedBox(width: 3),
                Text(
                  'Done',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            '$value%',
            style: TextStyle(
              color: palette.onPrimaryLight,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}
