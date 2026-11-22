import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:edtech/features/speaking_history/ui/widgets/history_lesson_card.dart';
import 'package:edtech/shared/extensions/extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/speaking_history_bloc.dart';

@RoutePage()
class SpeakingHistoryPage extends StatefulWidget implements AutoRouteWrapper {
  const SpeakingHistoryPage({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => sl<SpeakingHistoryBloc>()..add(SpeakingHistoryFetch()),
    child: this,
  );

  @override
  State<SpeakingHistoryPage> createState() => _SpeakingHistoryPageState();
}

class _SpeakingHistoryPageState extends State<SpeakingHistoryPage> {
  final _scrollController = ScrollController();
  TabsRouter? _tabs;
  bool _wasActive = true;

  /// How close to the bottom the list gets before the next page is asked for.
  static const double _loadMoreThreshold = 300;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tabs != null) return;
    final tabs = _tabs = context.tabsRouter;
    _wasActive = tabs.current.name == SpeakingHistoryRoute.name;
    tabs.addListener(_onTabChanged);
  }

  // The tab keeps its state while another is showing, so a recording finished
  // meanwhile is not in the list until it is asked again.
  void _onTabChanged() {
    final active = _tabs?.current.name == SpeakingHistoryRoute.name;
    if (active && !_wasActive && mounted) {
      context.read<SpeakingHistoryBloc>().add(SpeakingHistoryRefresh());
    }
    _wasActive = active;
  }

  @override
  void dispose() {
    _tabs?.removeListener(_onTabChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - _loadMoreThreshold) {
      // The bloc drops this unless there is a page left and none is in flight.
      context.read<SpeakingHistoryBloc>().add(SpeakingHistoryLoadMore());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(title: const Text('Speaking History')),
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<SpeakingHistoryBloc, SpeakingHistoryState>(
          builder: (context, state) => switch (state) {
            SpeakingHistoryInitial() || SpeakingHistoryLoading() => Center(
              child: CircularProgressIndicator(color: context.palette.primary),
            ),
            SpeakingHistoryError() => _Error(message: state.error),
            SpeakingHistoryLoaded() when state.lessons.isEmpty => const _Empty(),
            SpeakingHistoryLoaded() => _List(
              state: state,
              controller: _scrollController,
            ),
          },
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  final SpeakingHistoryLoaded state;
  final ScrollController controller;

  const _List({required this.state, required this.controller});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: context.palette.primary,
      onRefresh: () async =>
          context.read<SpeakingHistoryBloc>().add(SpeakingHistoryFetch()),
      child: ListView.separated(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        // One extra row carries the paging spinner.
        itemCount: state.lessons.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= state.lessons.length) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.palette.primary,
                  ),
                ),
              ),
            );
          }
          return HistoryLessonCard(state.lessons[index]);
        },
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mic_none_rounded, size: 64, color: context.palette.gray),
            const SizedBox(height: 16),
            Text('No recordings yet', style: context.text.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Finish a speaking task and your results will appear here.',
              style: context.text.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  final String message;

  const _Error({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: context.palette.gray),
            const SizedBox(height: 16),
            Text(
              message,
              style: context.text.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => context.read<SpeakingHistoryBloc>().add(
                SpeakingHistoryFetch(),
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
