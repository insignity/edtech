import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';

/// The learner's picture, round, that never leaves a hole.
///
/// While it downloads there is a spinner, and when there is no picture or it
/// cannot be fetched (a dead link, no connection) the initials stand in.
class ProfileAvatar extends StatelessWidget {
  final String? imageUrl;
  final String initials;
  final double radius;

  /// When set, a camera badge appears and the avatar can be tapped to change.
  final VoidCallback? onEdit;

  /// A new picture is being sent: dim the avatar and ignore taps.
  final bool uploading;

  const ProfileAvatar({
    super.key,
    required this.imageUrl,
    required this.initials,
    this.radius = 52,
    this.onEdit,
    this.uploading = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = radius * 2;
    final url = imageUrl;

    final picture = Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surface,
        border: Border.all(color: palette.border),
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            url == null
                ? _Initials(initials: initials, size: size)
                : Image.network(
                    url,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    // A new picture at the same address should not be served
                    // from a stale decode of the old one.
                    key: ValueKey(url),
                    // Not loadingBuilder: before the first byte arrives it
                    // reports no progress at all, which would show an empty
                    // gap. A frame exists only once there is something to draw.
                    frameBuilder:
                        (context, child, frame, loadedSynchronously) =>
                            loadedSynchronously || frame != null
                            ? child
                            : _Loading(
                                size: size,
                                key: const Key('avatar_loading'),
                              ),
                    errorBuilder: (context, _, _) =>
                        _Initials(initials: initials, size: size),
                  ),
            if (uploading)
              ColoredBox(
                key: const Key('avatar_uploading'),
                color: Colors.black45,
                child: Center(
                  child: SizedBox(
                    width: size * 0.3,
                    height: size * 0.3,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (onEdit == null) return picture;

    return Semantics(
      button: true,
      label: 'Change photo',
      child: GestureDetector(
        onTap: uploading ? null : onEdit,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            picture,
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                key: const Key('avatar_edit_badge'),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: palette.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.surface, width: 2),
                ),
                child: const Icon(
                  Icons.photo_camera_rounded,
                  size: 16,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  final String initials;
  final double size;

  const _Initials({required this.initials, required this.size});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: palette.primaryLight,
      child: Text(
        initials,
        key: const Key('avatar_initials'),
        style: TextStyle(
          color: palette.primary,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  final double size;

  const _Loading({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: context.palette.grayLight,
      child: SizedBox(
        width: size * 0.3,
        height: size * 0.3,
        child: const CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
