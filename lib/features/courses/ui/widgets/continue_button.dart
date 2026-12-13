import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

/// The floating "pick up where you left off" pill on the Courses screen.
class ContinueButton extends StatelessWidget {
  final String lessonName;

  /// The course is being fetched on the way to the lesson.
  final bool busy;
  final VoidCallback onPressed;

  /// Its height, so the list below can leave room for it.
  static const double height = 60;

  const ContinueButton({
    super.key,
    required this.lessonName,
    required this.onPressed,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      button: true,
      label: 'Continue: $lessonName',
      excludeSemantics: true,
      child: Material(
        key: const Key('continue_button'),
        // Deep plum, the thread's ink, on the light ground; the lighter brand
        // colour on dark, where plum would vanish.
        color: Theme.of(context).brightness == Brightness.dark
            ? palette.primary
            : AppColors.primaryDeep,
        elevation: 8,
        shadowColor: AppColors.primaryDeep.withValues(alpha: 0.5),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onPressed,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 20, 0),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.onPrimary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Continue',
                          style: TextStyle(
                            color: AppColors.onPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (lessonName.isNotEmpty)
                          Text(
                            lessonName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  busy
                      ? const SizedBox(
                          key: Key('continue_busy'),
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.onPrimary,
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
