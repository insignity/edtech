import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/extensions/extensions.dart';
import '../bloc/recording_bloc.dart';
import '../widgets/analysis_checklist.dart';
import '../widgets/mic_pulse.dart';
import '../widgets/waveform_bars.dart';

@RoutePage()
class RecordingPage extends StatelessWidget implements AutoRouteWrapper {
  final String lessonId;
  final String lessonTitle;

  /// The lesson that follows this one in its course, when the learner came
  /// from the course — carried through so the results can lead on to it.
  final String? nextLessonId;

  const RecordingPage({
    super.key,
    @PathParam('lessonId') required this.lessonId,
    this.lessonTitle = 'Retelling',
    this.nextLessonId,
  });

  @override
  Widget wrappedRoute(BuildContext context) =>
      BlocProvider(create: (_) => sl<RecordingBloc>(), child: this);

  /// Leaving while a take is being made, listened to, or waiting for a retry
  /// throws it away — worth one question. Once it has been sent, closing is
  /// free: the backend carries on grading without the screen.
  static bool _holdsUnsentTake(RecordingState state) =>
      state is RecordingInProgress ||
      state is RecordingReview ||
      state is RecordingFailed;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<RecordingBloc, RecordingState, bool>(
      selector: _holdsUnsentTake,
      builder: (context, holdsUnsentTake) => PopScope(
        canPop: !holdsUnsentTake,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final leave = await showLeaveRecordingDialog(context);
          if (leave && context.mounted) context.router.pop();
        },
        child: _buildScaffold(context),
      ),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: lessonTitle),
            Expanded(
              child: BlocConsumer<RecordingBloc, RecordingState>(
                listener: (context, state) {
                  if (state is RecordingAnalyzed) {
                    // Replace, so Back from results returns to the lesson
                    // rather than to a spent recording screen.
                    context.router.replace(
                      ResultsRoute(
                        result: state.result,
                        lessonId: lessonId,
                        lessonTitle: lessonTitle,
                        nextLessonId: nextLessonId,
                      ),
                    );
                  }
                },
                builder: (context, state) => switch (state) {
                  RecordingReady() => const _Ready(),
                  RecordingIdle() => Center(
                    child: CircularProgressIndicator(color: context.palette.primary),
                  ),
                  RecordingPermissionDenied() => const _PermissionDenied(),
                  RecordingInProgress() => _Capture(state: state),
                  RecordingReview() => _Review(
                    state: state,
                    lessonId: lessonId,
                  ),
                  RecordingAnalyzing() => _Analyzing(state: state),
                  RecordingAnalyzed() => const SizedBox.shrink(),
                  RecordingFailed() => _Failed(
                    state: state,
                    lessonId: lessonId,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks whether to drop an unsent recording. True means leave.
Future<bool> showLeaveRecordingDialog(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Leave without sending?'),
      content: const Text(
        "Your recording hasn't been sent for analysis. If you leave now, it "
        'will be lost.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Stay'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: context.palette.errorText),
          child: const Text('Leave'),
        ),
      ],
    ),
  );
  return leave ?? false;
}

class _Header extends StatelessWidget {
  final String title;

  const _Header({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.palette.grayLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.router.maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: context.palette.darkText,
          ),
          Expanded(
            child: Text(
              title,
              style: context.text.titleLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// What the learner sees before anything is recorded: what to do, and a button
/// that starts the microphone only when they press it.
class _Ready extends StatelessWidget {
  const _Ready();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      children: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.palette.primaryLight,
            ),
            child: Icon(
              Icons.mic_rounded,
              size: 40,
              color: context.palette.primary,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Retell the lesson',
          textAlign: TextAlign.center,
          style: context.text.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Say what you remember in your own words. Aim for 1 minute — the '
          'recording ends at ${_formatDuration(RecordingBloc.maxDuration)}.',
          textAlign: TextAlign.center,
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: 28),
        const _Tip(
          icon: Icons.menu_book_outlined,
          text: "Don't read it out — retell it as you would to a friend.",
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: () =>
              context.read<RecordingBloc>().add(RecordingRequested()),
          icon: const Icon(Icons.mic_rounded),
          label: const Text('Start recording'),
        ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Tip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: context.palette.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );
  }
}

class _Capture extends StatelessWidget {
  final RecordingInProgress state;

  const _Capture({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const MicPulse(),
          const SizedBox(height: 22),
          Text(
            _formatDuration(state.elapsed),
            style: context.text.displaySmall!.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'max ${_formatDuration(RecordingBloc.maxDuration)}',
            style: context.text.labelMedium,
          ),
          const SizedBox(height: 22),
          WaveformBars(levels: state.levels),
          const SizedBox(height: 30),
          _StopButton(
            onPressed: () =>
                context.read<RecordingBloc>().add(RecordingStopRequested()),
          ),
        ],
      ),
    );
  }
}

class _StopButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _StopButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Stop recording',
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.palette.surface,
            boxShadow: [
              BoxShadow(
                color: context.palette.darkText.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  final RecordingReview state;
  final String lessonId;

  const _Review({required this.state, required this.lessonId});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RecordingBloc>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        // Both CTAs run the full width of the screen, as in the design.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                WaveformBars(
                  levels: state.levels,
                  color: context.palette.primarySoft,
                ),
                const SizedBox(height: 20),
                _PlayButton(
                  isPlaying: state.isPlaying,
                  onPressed: () => bloc.add(RecordingPlaybackToggled()),
                ),
                const SizedBox(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: state.progress,
                      minHeight: 4,
                      backgroundColor: context.palette.primaryLight,
                      color: context.palette.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _formatDuration(state.duration),
                  style: context.text.titleLarge!.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => bloc.add(RecordingSubmitted(lessonId)),
            child: const Text('Send for analysis'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => bloc.add(RecordingDiscarded()),
            child: const Text('Re-record'),
          ),
        ],
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onPressed;

  const _PlayButton({required this.isPlaying, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPlaying ? 'Pause' : 'Play',
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.palette.primaryLight,
          ),
          child: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 30,
            color: context.palette.primary,
          ),
        ),
      ),
    );
  }
}

class _Analyzing extends StatelessWidget {
  final RecordingAnalyzing state;

  const _Analyzing({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Analyzing your recording…', style: context.text.titleLarge),
          const SizedBox(height: 26),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.progress,
                minHeight: 6,
                backgroundColor: context.palette.primaryLight,
                color: context.palette.primary,
              ),
            ),
          ),
          const SizedBox(height: 26),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: AnalysisChecklist(completed: state.completed),
          ),
          const SizedBox(height: 26),
          Text(
            "In a few seconds we'll show your result. It will also be saved in "
            'History.',
            textAlign: TextAlign.center,
            style: context.text.labelMedium,
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => context.router.maybePop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  final RecordingFailed state;
  final String lessonId;

  const _Failed({required this.state, required this.lessonId});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.palette.errorLight,
            ),
            child: Icon(
              Icons.error_outline_rounded,
              size: 30,
              color: context.palette.errorText,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            state.noSpeech
                ? "We couldn't hear you"
                : "Couldn't process the recording",
            textAlign: TextAlign.center,
            style: context.text.titleLarge,
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              state.noSpeech
                  ? 'Check that your microphone is on and not muted, then '
                        'record again and speak clearly.'
                  // The backend hands back a message meant for the learner;
                  // fall back to reassurance when the failure was on our side.
                  : state.message ??
                        'Something went wrong on our side. Your recording is '
                            'still here — try sending it again.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
          ),
          const SizedBox(height: 26),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.noSpeech)
                  ElevatedButton.icon(
                    onPressed: () => context.read<RecordingBloc>().add(
                      RecordingDiscarded(),
                    ),
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Record again'),
                  )
                else
                  ElevatedButton(
                    onPressed: () => context.read<RecordingBloc>().add(
                      RecordingSubmitted(lessonId),
                    ),
                    child: const Text('Retry'),
                  ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => context.router.maybePop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionDenied extends StatelessWidget {
  const _PermissionDenied();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.palette.primaryLight,
            ),
            child: Icon(
              Icons.mic_off_rounded,
              size: 30,
              color: context.palette.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Microphone access is off',
            textAlign: TextAlign.center,
            style: context.text.titleLarge,
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(
              'Allow the microphone in system settings to record your '
              'retelling.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
          ),
          const SizedBox(height: 26),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.router.maybePop(),
                child: const Text('Go back'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
