import 'package:flutter/material.dart';

/// One look for every tour: a plain dim, a crisp outline, no animation.
abstract class TourStyle {
  static const shadow = Colors.black;
  static const opacity = 0.75;
  static const transition = Duration.zero;
  static const outline = BorderSide(color: Colors.white, width: 2);
}

/// The text block shown next to a highlighted element during a tour.
class TourTip extends StatelessWidget {
  final String title;
  final String body;
  final String step;

  const TourTip({
    super.key,
    required this.title,
    required this.body,
    required this.step,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Tap anywhere to continue',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }
}
