import 'dart:async';

import 'package:edtech/core/router/observers/app_route_observer.dart';
import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/router/app_router.dart';
import 'core/services/crash/crash_reporting.dart';
import 'core/services/cache/response_cache.dart';
import 'core/services/session/session_events.dart';
import 'core/services/theme/theme_service.dart';
import 'core/sl/injection.dart';
import 'core/utils/app_bloc_observer.dart';
import 'features/auth/ui/bloc/auth_bloc.dart';
import 'features/courses/ui/bloc/course_details/course_details_bloc.dart';
import 'features/courses/ui/bloc/courses/courses_bloc.dart';
import 'features/courses/ui/bloc/lesson/lesson_bloc.dart';
import 'features/profile/ui/bloc/profile_bloc.dart';
import 'features/recording/data/services/speaking_attempt_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Start reporting before anything else, so failures during setup are caught.
  final crashReporter = await initCrashReporting();

  Bloc.observer = AppBlocObserver(crashReporter);
  injectServiceLocator(crashReporter);
  // Before the first frame, so the app opens in the theme it was left in.
  await sl<ThemeService>().load();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AuthBloc>()),
        BlocProvider(create: (_) => sl<ProfileBloc>()),
        BlocProvider(create: (_) => sl<CoursesBloc>()),
        BlocProvider(create: (_) => sl<CourseDetailsBloc>()),
        BlocProvider(create: (_) => sl<LessonBloc>()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _appRouter = AppRouter(sl());
  late final StreamSubscription<void> _sessionSubscription;

  @override
  void initState() {
    super.initState();
    // The route guard only runs on navigation, so a session that dies while the
    // user is already inside the app has to be handled from here — otherwise
    // they sit on a screen where every request 401s.
    _sessionSubscription = sl<SessionEvents>().onExpired.listen((_) {
      // Expiry never goes through AuthRepository.logout, so the cached
      // transcripts have to be dropped from here too.
      sl<SpeakingAttemptStore>().clear();
      sl<ResponseCache>().clear();
      _appRouter.replaceAll([LoginRoute()]);
    });
  }

  @override
  void dispose() {
    _sessionSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: sl<ThemeService>(),
      builder: (context, mode, _) => MaterialApp.router(
        title: 'Flutter Demo',
        theme: AppThemes.light,
        darkTheme: AppThemes.dark,
        themeMode: mode,
        routerConfig: _appRouter.config(
          navigatorObservers: () => [AppRouteObserver()],
        ),
        // Screens without an app bar leave the status bar to the platform,
        // which follows the phone's setting, not the one chosen in the app.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
