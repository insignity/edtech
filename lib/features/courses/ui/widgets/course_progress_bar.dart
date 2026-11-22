import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

/// The bar's color for [percent]: red up to 20, orange up to 40, yellow up to
/// 60, green above that. The upper bound of each band belongs to it.
Color courseProgressColor(int percent) {
  if (percent <= 20) return const Color(0xFFD64545);
  if (percent <= 40) return const Color(0xFFE8812F);
  if (percent <= 60) return const Color(0xFFE2B52B);
  return const Color(0xFF3FA06A);
}

/// A course's progress as a colored bar with its percentage, or a "Done" badge
/// once it reaches 100.
class CourseProgressBar extends StatelessWidget {
  final int percent;

  const CourseProgressBar({super.key, required this.percent});

  bool get isDone => percent >= 100;

  @override
  Widget build(BuildContext context) {
    final value = percent.clamp(0, 100);
    final color = courseProgressColor(value);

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
                backgroundColor: context.palette.grayLight,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        if (isDone)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color,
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
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}
