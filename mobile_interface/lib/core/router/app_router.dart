import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/landing_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/attendance/screens/attendance_screen.dart';
import '../../features/checkin/screens/checkin_screen.dart';
import '../../features/finance/screens/finance_screen.dart';
import '../../features/grades/screens/grades_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/shell/screens/app_shell.dart';
import '../../features/timetable/screens/timetable_screen.dart';
import 'app_routes.dart';
import 'splash_screen.dart';

/// Profile isn't a shell branch, but still needs to be listed here or
/// `redirect` below would immediately bounce it back to Home.
const _allowedLoggedInPaths = [
  AppRoutes.home,
  AppRoutes.timetable,
  AppRoutes.attendance,
  AppRoutes.checkin,
  AppRoutes.grades,
  AppRoutes.finance,
  AppRoutes.profile,
];

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _AuthRefreshListenable(ref),
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final path = state.matchedLocation;

      if (authState.isLoading) {
        return path == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final isAuthenticated = authState.value?.isAuthenticated ?? false;

      if (!isAuthenticated) {
        final onAuthScreen =
            path == AppRoutes.landing || path == AppRoutes.login;
        return onAuthScreen ? null : AppRoutes.landing;
      }

      final onAllowedPath = _allowedLoggedInPaths.contains(path);
      return onAllowedPath ? null : AppRoutes.home;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.landing,
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.timetable,
                builder: (context, state) => TimetableScreen(
                  initialShowExams: state.uri.queryParameters['tab'] == 'exams',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.attendance,
                builder: (context, state) => AttendanceScreen(
                  initialShowAbsences: state.uri.queryParameters['tab'] == 'absences',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.checkin,
                builder: (context, state) => const CheckinScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.grades,
                builder: (context, state) => const GradesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.finance,
                builder: (context, state) => const FinanceScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Bridges [authProvider] to go_router's `Listenable`-based refresh
/// mechanism, so `redirect` re-runs on auth state changes, not just
/// navigation events.
class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Ref ref) {
    ref.listen(authProvider, (_, _) => notifyListeners());
  }
}
