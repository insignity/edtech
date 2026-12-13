import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:edtech/core/router/app_router.dart';
import 'package:edtech/core/services/onboarding/onboarding_service.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/features/nav_bar/widgets/glass_nav_bar.dart';
import 'package:edtech/shared/widgets/tour_tip.dart';
import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

/// Id the "seen" flag is stored under; change it to show the tour again to
/// everyone after the tabs change.
const navBarTourId = 'nav_bar';

@RoutePage()
class NavBarPage extends StatefulWidget {
  const NavBarPage({super.key});

  @override
  State<NavBarPage> createState() => _NavBarPageState();
}

class _NavBarPageState extends State<NavBarPage> {
  final _tabKeys = List.generate(3, (_) => GlobalKey());
  late final StreamSubscription<void> _replaySubscription;
  TabsRouter? _tabsRouter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showTourOnce());
    // "Show tips again" in Profile: jump to Courses and run the tour at once.
    _replaySubscription = sl<OnboardingService>().onReplay.listen((_) {
      _tabsRouter?.setActiveIndex(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showTourOnce();
      });
    });
  }

  @override
  void dispose() {
    _replaySubscription.cancel();
    super.dispose();
  }

  Future<void> _showTourOnce() async {
    final onboarding = sl<OnboardingService>();
    if (await onboarding.isSeen(navBarTourId) || !mounted) return;

    TutorialCoachMark(
      targets: [
        _target(
          0,
          'courses',
          'Courses',
          'Pick a course and watch short video lessons. '
              'Pull the list down to refresh it.',
        ),
        _target(
          1,
          'history',
          'History',
          'Every retelling you record lands here, with its score and feedback.',
        ),
        _target(
          2,
          'profile',
          'Profile',
          'Your account. You can also log out or delete it from here.',
        ),
      ],
      colorShadow: TourStyle.shadow,
      opacityShadow: TourStyle.opacity,
      pulseEnable: false,
      focusAnimationDuration: TourStyle.transition,
      unFocusAnimationDuration: TourStyle.transition,
      paddingFocus: 6,
      textSkip: 'Skip',
      textStyleSkip: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
      ),
      onFinish: () => onboarding.markSeen(navBarTourId),
      onSkip: () {
        onboarding.markSeen(navBarTourId);
        return true;
      },
    ).show(context: context, rootOverlay: true);
  }

  TargetFocus _target(int index, String id, String title, String body) {
    return TargetFocus(
      identify: id,
      keyTarget: _tabKeys[index],
      shape: ShapeLightFocus.RRect,
      radius: 16,
      borderSide: TourStyle.outline,
      enableOverlayTab: true,
      contents: [
        TargetContent(
          align: ContentAlign.top,
          child: TourTip(
            title: title,
            body: body,
            step: 'Step ${index + 1} of ${_tabKeys.length}',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      routes: const [CoursesRoute(), SpeakingHistoryRoute(), ProfileRoute()],
      homeIndex: 0,
      builder: (context, child) {
        final tabsRouter = context.tabsRouter;
        _tabsRouter = tabsRouter;
        return Scaffold(
          // The page scrolls under the glass bar instead of stopping above it.
          extendBody: true,
          body: child,
          bottomNavigationBar: GlassNavBar(
            currentIndex: tabsRouter.activeIndex,
            onTap: tabsRouter.setActiveIndex,
            itemKeys: _tabKeys,
            items: const [
              GlassNavItem(
                label: 'Courses',
                icon: Icons.school_outlined,
                selectedIcon: Icons.school_rounded,
              ),
              GlassNavItem(
                label: 'History',
                icon: Icons.insights_outlined,
                selectedIcon: Icons.insights_rounded,
              ),
              GlassNavItem(
                label: 'Profile',
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
              ),
            ],
          ),
        );
      },
    );
  }
}
