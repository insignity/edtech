import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/courses/models/course_model.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:edtech/shared/models/course_level.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/app_router.dart';
import '../bloc/courses/courses_bloc.dart';

/// The thread: the loop in "LingLoop" drawn out into a path. Courses hang on it
/// on the home screen, lessons on it inside a course, and its one filled node
/// is always where "Continue" leads.

/// Width of the column the thread runs down; its centre is the thread.
const double threadGutter = 28;

const double _threadWidth = 2;

/// Where the learner stands with a stop on the thread, as its node shows.
enum ThreadStop {
  /// Finished: a filled node with a tick.
  done,

  /// Where "Continue" leads: a filled node with a halo.
  current,

  /// Open but not started: a hollow node.
  upcoming,

  /// Not open yet: a faint hollow node.
  locked,
}

/// The heading colour: deep plum on the light ground, soft lavender on dark.
Color threadInk(BuildContext context) => context.palette.onPrimaryLight;

/// The free end of the thread: it comes in from the screen edge, makes one
/// loop and drops into the first stop.
class ThreadLoop extends StatelessWidget {
  /// How far the screen edge is to the left of this widget.
  final double edgeOffset;

  const ThreadLoop({super.key, required this.edgeOffset});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      width: double.infinity,
      child: CustomPaint(
        painter: _LoopPainter(
          color: context.palette.primary,
          edgeOffset: edgeOffset,
        ),
      ),
    );
  }
}

class _LoopPainter extends CustomPainter {
  final Color color;
  final double edgeOffset;

  const _LoopPainter({required this.color, required this.edgeOffset});

  @override
  void paint(Canvas canvas, Size size) {
    const x = threadGutter / 2;
    final h = size.height;
    final path = Path()
      ..moveTo(-edgeOffset, h * 0.55)
      ..cubicTo(-edgeOffset * 0.4, h * 0.6, x + 34, h * 0.55, x + 30, h * 0.22)
      ..cubicTo(x + 27, -h * 0.02, x - 6, h * 0.02, x - 2, h * 0.3)
      ..cubicTo(x, h * 0.5, x, h * 0.75, x, h);

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _threadWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LoopPainter old) =>
      old.color != color || old.edgeOffset != edgeOffset;
}

/// One stop on the thread: the node in the left gutter and [child] beside it.
/// The whole row is the tap target.
class ThreadRow extends StatelessWidget {
  final ThreadStop stop;

  /// The last stop ends the thread.
  final bool isLast;

  /// How far down the row the node sits: level with the middle of the first
  /// line of [child].
  final double nodeY;

  /// Space under the row, which the thread runs through to the next stop.
  final double gap;

  final VoidCallback onTap;
  final Widget child;
  final Widget? trailing;

  const ThreadRow({
    super.key,
    required this.stop,
    required this.isLast,
    required this.onTap,
    required this.child,
    this.trailing,
    this.nodeY = 15,
    this.gap = 30,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // Transparent, so the press ripple is drawn here, clipped to the row's
    // corners, and not on whatever ground lies underneath.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: threadGutter,
                child: CustomPaint(
                  painter: _NodePainter(
                    stop: stop,
                    isLast: isLast,
                    nodeY: nodeY,
                    thread: palette.primary,
                    halo: palette.primarySoft,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 8 : gap),
                  child: child,
                ),
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Align(alignment: Alignment.topCenter, child: trailing),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A course on the home thread: its name, how far along it is and a bar.
class CourseThreadTile extends StatelessWidget {
  final CourseModel course;
  final ThreadStop stop;
  final bool isLast;

  const CourseThreadTile(
    this.course, {
    super.key,
    required this.stop,
    required this.isLast,
  });

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<CoursesBloc>();
    await context.router.push(CourseDetailsRoute(id: course.id));
    // Progress may have moved inside the course; the cache makes this free
    // unless a lesson was completed.
    bloc.add(CoursesFetchAll());
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final percent = (course.progressPercent ?? 0).clamp(0, 100);
    final done = (percent * course.lessonsCount / 100).round();
    final level = CourseLevel.parse(course.englishLevel);

    final meta = switch (stop) {
      ThreadStop.done => 'Completed · ${course.lessonsCount} lessons',
      _ when percent > 0 => '$done of ${course.lessonsCount} · $percent%',
      _ => level?.hint ?? '${course.lessonsCount} lessons',
    };

    return ThreadRow(
      stop: stop,
      isLast: isLast,
      onTap: () => _open(context),
      trailing: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Icon(Icons.chevron_right_rounded, color: palette.grayMuted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            course.name,
            style:
                context.text.titleLarge!.copyWith(
                  fontWeight: stop == ThreadStop.current
                      ? FontWeight.w800
                      : FontWeight.w700,
                ) +
                threadInk(context),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            meta,
            style: context.text.labelMedium! + palette.gray,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          _Bar(fraction: percent / 100),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double fraction;

  const _Bar({required this.fraction});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fraction),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => LinearProgressIndicator(
          value: value,
          minHeight: 7,
          backgroundColor: palette.primarySoft.withValues(alpha: 0.6),
          valueColor: AlwaysStoppedAnimation(palette.primary),
        ),
      ),
    );
  }
}

class _NodePainter extends CustomPainter {
  final ThreadStop stop;
  final bool isLast;
  final double nodeY;
  final Color thread;
  final Color halo;

  const _NodePainter({
    required this.stop,
    required this.isLast,
    required this.nodeY,
    required this.thread,
    required this.halo,
  });

  static const double _radius = 9;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final line = Paint()
      ..color = thread
      ..strokeWidth = _threadWidth
      ..strokeCap = StrokeCap.round;

    // The thread runs into the node from above and, unless this is the end,
    // on out of it below; it never crosses the node itself.
    canvas.drawLine(Offset(x, 0), Offset(x, nodeY - _radius), line);
    if (!isLast) {
      canvas.drawLine(Offset(x, nodeY + _radius), Offset(x, size.height), line);
    }

    final centre = Offset(x, nodeY);
    switch (stop) {
      case ThreadStop.current:
        canvas.drawCircle(centre, _radius + 5, Paint()..color = halo);
        canvas.drawCircle(centre, _radius, Paint()..color = thread);
      case ThreadStop.done:
        canvas.drawCircle(centre, _radius, Paint()..color = thread);
        final tick = Path()
          ..moveTo(x - 4, nodeY)
          ..lineTo(x - 1, nodeY + 3)
          ..lineTo(x + 4, nodeY - 3);
        canvas.drawPath(
          tick,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case ThreadStop.upcoming:
      case ThreadStop.locked:
        canvas.drawCircle(
          centre,
          _radius - 1,
          Paint()
            ..color = stop == ThreadStop.locked
                ? thread.withValues(alpha: 0.4)
                : thread
            ..style = PaintingStyle.stroke
            ..strokeWidth = _threadWidth,
        );
    }
  }

  @override
  bool shouldRepaint(_NodePainter old) =>
      old.stop != stop ||
      old.isLast != isLast ||
      old.nodeY != nodeY ||
      old.thread != thread ||
      old.halo != halo;
}
