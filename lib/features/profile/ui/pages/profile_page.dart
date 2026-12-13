import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/services/onboarding/onboarding_service.dart';
import 'package:edtech/core/services/permissions/app_settings_opener.dart';
import 'package:edtech/core/services/theme/theme_service.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/auth/ui/bloc/auth_bloc.dart';
import 'package:edtech/features/profile/data/services/avatar_picker.dart';
import 'package:edtech/features/profile/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/extensions/extensions.dart';
import '../bloc/profile_bloc.dart';
import '../widgets/delete_account_dialog.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/theme_mode_selector.dart';

@RoutePage()
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final bloc = context.read<ProfileBloc>();

  @override
  void initState() {
    bloc.add(FetchProfile());
    super.initState();
  }

  Future<void> _refresh() async {
    bloc.add(RefreshProfile());
    await bloc.stream
        .firstWhere((s) => s is ProfileLoaded || s is ProfileError)
        .timeout(const Duration(seconds: 15), onTimeout: () => bloc.state);
  }

  Future<void> _changeAvatar() async {
    try {
      final path = await sl<AvatarPicker>().pick();
      // null: they closed the picker without choosing.
      if (path != null && mounted) bloc.add(UploadAvatar(path));
    } on PhotoAccessDeniedException {
      if (mounted) _askForPhotoAccess();
    } catch (_) {
      if (mounted) _showMessage("Couldn't open your photos.");
    }
  }

  /// Photo access is off, and only the learner can turn it back on — so say
  /// so, and put the Settings page one tap away.
  void _askForPhotoAccess() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Allow access to your photos in Settings to choose a picture.',
        ),
        duration: const Duration(seconds: 8),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'Open Settings',
          textColor: AppColors.onPrimary,
          onPressed: () => sl<AppSettingsOpener>().open(),
        ),
      ),
    );
  }

  void _showMessage(String text, {Color color = AppColors.error}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthLoggedOut) {
              context.router.replaceAll([LoginRoute()]);
            }
          },
          child: BlocConsumer<ProfileBloc, ProfileState>(
            listener: (context, state) {
              if (state is ProfileDeleted) {
                // account is gone on the server — clear tokens and leave
                context.read<AuthBloc>().add(Logout());
              } else if (state is ProfileLoaded && state.refreshFailed) {
                _showMessage("Couldn't refresh. Check your connection.");
              } else if (state is ProfileLoaded && state.avatarError != null) {
                _showMessage(state.avatarError!);
              }
            },
            builder: (context, state) {
              if (state is ProfileLoaded) {
                return BlocListener<ProfileBloc, ProfileState>(
                  // Only the moment an upload ends well; failures are said above.
                  listenWhen: (previous, current) =>
                      previous is ProfileLoaded &&
                      previous.avatarUploading &&
                      current is ProfileLoaded &&
                      !current.avatarUploading &&
                      current.avatarError == null,
                  listener: (context, _) =>
                      _showMessage('Photo updated.', color: AppColors.success),
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _refresh,
                    child: _ProfileContent(
                      user: state.user,
                      uploadingAvatar: state.avatarUploading,
                      onChangePhoto: _changeAvatar,
                    ),
                  ),
                );
              }

              if (state is ProfileLoading || state is ProfileDeleting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is ProfileError) {
                return _LoadFailed(onRetry: () => bloc.add(FetchProfile()));
              }

              return const SizedBox();
            },
          ),
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  final UserModel user;
  final bool uploadingAvatar;
  final VoidCallback onChangePhoto;

  const _ProfileContent({
    required this.user,
    required this.uploadingAvatar,
    required this.onChangePhoto,
  });

  Future<void> _showTipsAgain() async {
    final onboarding = sl<OnboardingService>();
    await onboarding.reset();
    onboarding.requestReplay();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final phone = user.phone?.trim() ?? '';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // The floating nav bar covers the bottom edge; keep the last button
      // clear of it.
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _Header(
          user: user,
          uploading: uploadingAvatar,
          onChangePhoto: onChangePhoto,
        ),
        const SizedBox(height: 28),

        _Section(
          title: 'Account',
          children: [
            _InfoRow(
              icon: Icons.mail_outline_rounded,
              label: 'Email',
              value: user.email,
            ),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: phone.isEmpty ? 'Not provided' : phone,
              muted: phone.isEmpty,
            ),
          ],
        ),
        const SizedBox(height: 20),

        _Section(
          title: 'Appearance',
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: ThemeModeSelector(service: sl<ThemeService>()),
            ),
          ],
        ),
        const SizedBox(height: 20),

        _Section(
          title: 'Help',
          children: [
            _ActionRow(
              icon: Icons.lightbulb_outline_rounded,
              label: 'Show tips again',
              onTap: _showTipsAgain,
            ),
          ],
        ),
        const SizedBox(height: 28),

        OutlinedButton(
          onPressed: () => context.read<AuthBloc>().add(Logout()),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.errorText,
            side: BorderSide(color: palette.errorText),
          ),
          child: const Text('Log out'),
        ),
        // Well apart from Log out: this one cannot be undone.
        const SizedBox(height: 32),
        TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const DeleteAccountDialog(),
          ),
          style: TextButton.styleFrom(foregroundColor: palette.errorText),
          child: const Text('Delete Account'),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final UserModel user;
  final bool uploading;
  final VoidCallback onChangePhoto;

  const _Header({
    required this.user,
    required this.uploading,
    required this.onChangePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final name = user.fullName;

    return Column(
      children: [
        ProfileAvatar(
          imageUrl: user.avatarImageUrl,
          initials: user.initials,
          radius: 52,
          uploading: uploading,
          onEdit: onChangePhoto,
        ),
        const SizedBox(height: 14),
        Text(
          name.isEmpty ? user.email : name,
          textAlign: TextAlign.center,
          style: context.text.titleLarge,
        ),
        // The email is already the title when there is no name.
        if (name.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(user.email, style: context.text.bodyMedium),
        ],
      ],
    );
  }
}

/// A titled group of rows in one rounded card.
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title.toUpperCase(), style: context.text.labelSmall),
        ),
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) Divider(height: 1, color: palette.border),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool muted;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: palette.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.text.labelMedium),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium!.copyWith(
                    color: muted ? palette.grayMuted : palette.darkText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22, color: palette.primary),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: context.text.titleMedium)),
            Icon(Icons.chevron_right_rounded, color: palette.grayMuted),
          ],
        ),
      ),
    );
  }
}

class _LoadFailed extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadFailed({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 48,
              color: context.palette.grayMuted,
            ),
            const SizedBox(height: 16),
            Text(
              "Couldn't load your profile",
              style: context.text.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
