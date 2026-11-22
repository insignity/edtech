import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// A progress bar for a lesson video that can be tapped or dragged to jump to
/// a moment. Sits over the bottom edge of the picture.
class VideoSeekBar extends StatelessWidget {
  final VideoPlayerController controller;

  const VideoSeekBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // A soft shade so the thin line stays readable over bright frames.
        // It must not take taps: those belong to play/pause underneath.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller,
            builder: (context, value, _) => SeekBar(
              position: value.position,
              duration: value.duration,
              buffered: value.buffered.isEmpty
                  ? Duration.zero
                  : value.buffered.last.end,
              onSeek: controller.seekTo,
            ),
          ),
        ),
      ],
    );
  }
}

/// The bar itself, with no knowledge of a player — position in, seek out.
class SeekBar extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final Duration buffered;
  final ValueChanged<Duration> onSeek;

  const SeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.buffered = Duration.zero,
  });

  /// The touch target is much taller than the line it draws: a 3px strip is
  /// impossible to hit with a thumb.
  static const double touchHeight = 32;

  static const double _sidePadding = 14;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  /// Where the finger is while dragging; the player's own position is ignored
  /// until the finger lifts, so the thumb does not fight the picture.
  double? _dragFraction;

  bool get _enabled => widget.duration > Duration.zero;

  double _fractionAt(double dx, double width) {
    final track = width - SeekBar._sidePadding * 2;
    if (track <= 0) return 0;
    return ((dx - SeekBar._sidePadding) / track).clamp(0.0, 1.0);
  }

  void _seekTo(double fraction) {
    widget.onSeek(widget.duration * fraction);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final dragging = _dragFraction != null;
        final played = _dragFraction ?? _ratio(widget.position);
        final buffered = _ratio(widget.buffered);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _enabled
              ? (d) => _seekTo(_fractionAt(d.localPosition.dx, width))
              : null,
          onHorizontalDragStart: _enabled
              ? (d) => setState(
                  () => _dragFraction = _fractionAt(d.localPosition.dx, width),
                )
              : null,
          onHorizontalDragUpdate: _enabled
              ? (d) => setState(
                  () => _dragFraction = _fractionAt(d.localPosition.dx, width),
                )
              : null,
          onHorizontalDragEnd: _enabled
              ? (_) {
                  final fraction = _dragFraction;
                  setState(() => _dragFraction = null);
                  if (fraction != null) _seekTo(fraction);
                }
              : null,
          onHorizontalDragCancel: () {
            if (_dragFraction != null) setState(() => _dragFraction = null);
          },
          child: SizedBox(
            height: SeekBar.touchHeight,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SeekBarPainter(
                      played: played,
                      buffered: buffered,
                      dragging: dragging,
                      enabled: _enabled,
                    ),
                  ),
                ),
                if (dragging)
                  _TimeBubble(
                    text:
                        '${formatVideoTime(widget.duration * played)} / '
                        '${formatVideoTime(widget.duration)}',
                    thumbX:
                        SeekBar._sidePadding +
                        (width - SeekBar._sidePadding * 2) * played,
                    barWidth: width,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  double _ratio(Duration d) {
    if (!_enabled) return 0;
    return (d.inMilliseconds / widget.duration.inMilliseconds).clamp(0.0, 1.0);
  }
}

class _SeekBarPainter extends CustomPainter {
  final double played;
  final double buffered;
  final bool dragging;
  final bool enabled;

  _SeekBarPainter({
    required this.played,
    required this.buffered,
    required this.dragging,
    required this.enabled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final left = SeekBar._sidePadding;
    final right = size.width - SeekBar._sidePadding;
    final trackWidth = right - left;
    if (trackWidth <= 0) return;

    final y = size.height / 2;
    final thickness = dragging ? 5.0 : 3.0;
    final radius = Radius.circular(thickness);

    RRect segment(double fraction) => RRect.fromLTRBR(
      left,
      y - thickness / 2,
      left + trackWidth * fraction,
      y + thickness / 2,
      radius,
    );

    canvas.drawRRect(segment(1), Paint()..color = Colors.white24);
    if (!enabled) return;

    canvas.drawRRect(segment(buffered), Paint()..color = Colors.white38);
    canvas.drawRRect(segment(played), Paint()..color = Colors.white);

    final thumbCenter = Offset(left + trackWidth * played, y);
    canvas.drawCircle(
      thumbCenter,
      dragging ? 9 : 6,
      Paint()
        ..color = Colors.black45
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(
      thumbCenter,
      dragging ? 8 : 5.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_SeekBarPainter old) =>
      old.played != played ||
      old.buffered != buffered ||
      old.dragging != dragging ||
      old.enabled != enabled;
}

class _TimeBubble extends StatelessWidget {
  final String text;
  final double thumbX;
  final double barWidth;

  const _TimeBubble({
    required this.text,
    required this.thumbX,
    required this.barWidth,
  });

  static const double _width = 96;

  @override
  Widget build(BuildContext context) {
    final left = (thumbX - _width / 2).clamp(
      0.0,
      (barWidth - _width).clamp(0.0, double.infinity),
    );

    return Positioned(
      left: left,
      bottom: SeekBar.touchHeight - 4,
      width: _width,
      child: IgnorePointer(
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// `1:05`, or `1:02:05` once past an hour.
String formatVideoTime(Duration d) {
  final total = d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}
