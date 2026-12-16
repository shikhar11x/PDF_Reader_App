import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/admin_settings_screen.dart';
import '../../features/admin/presentation/admin_shell.dart';
import '../../features/admin/reports/admin_report_form_screen.dart';
import '../../features/admin/reports/admin_reports_screen.dart';
import '../../features/admin/updates/admin_update_form_screen.dart';
import '../../features/admin/updates/admin_updates_screen.dart';
import '../../features/admin/users/admin_user_detail_screen.dart';
import '../../features/admin/users/admin_users_screen.dart';
import '../../features/auth/data/auth_providers.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/home/presentation/user_home_screen.dart';
import '../../features/home/presentation/user_shell.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reports/presentation/report_detail_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/updates/presentation/update_detail_screen.dart';
import '../../features/updates/presentation/updates_screen.dart';

class AppRoutes {
  AppRoutes._();
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // User area
  static const home = '/home';
  static const reports = '/reports';
  static const updates = '/updates';
  static const profile = '/profile';

  // Admin area
  static const admin = '/admin';
  static const adminReports = '/admin/reports';
  static const adminUsers = '/admin/users';
  static const adminUpdates = '/admin/updates';
  static const adminSettings = '/admin/settings';

  static const publicRoutes = {login, register, forgotPassword};
  static const userRoutes = {home, reports, updates, profile};

  static bool isAdminPath(String location) =>
      location == admin || location.startsWith('$admin/');

  static bool isUserPath(String location) =>
      userRoutes.any((r) => location == r || location.startsWith('$r/'));
}

/// Lets GoRouter re-run its redirect whenever auth or role changes.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authStateProvider, (_, _) => notifyListeners());
    ref.listen(userRoleProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;
      final isPublic = AppRoutes.publicRoutes.contains(location);

      if (auth.isLoading) return AppRoutes.splash;

      final user = auth.value;
      if (user == null) {
        return isPublic ? null : AppRoutes.login;
      }

      final role = ref.read(userRoleProvider);
      if (role.isLoading) return AppRoutes.splash;

      // UI guard only. Firestore rules are the real protection.
      final isAdmin = role.value == UserRole.admin;
      final target = isAdmin ? AppRoutes.admin : AppRoutes.home;

      if (location == AppRoutes.splash || isPublic) return target;
      if (AppRoutes.isAdminPath(location) && !isAdmin) return AppRoutes.home;
      if (isAdmin && AppRoutes.isUserPath(location)) {
        return AppRoutes.admin;
      }

      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),

      // ---------- Normal user area ----------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => UserShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const UserHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.reports,
              builder: (_, _) => const ReportsScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) => ReportDetailScreen(
                    id: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.updates,
              builder: (_, _) => const UpdatesScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) => UpdateDetailScreen(
                    id: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ---------- Admin area ----------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.admin,
                builder: (_, _) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminReports,
              builder: (_, _) => const AdminReportsScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (_, _) => const AdminReportFormScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => AdminReportFormScreen(
                    reportId: state.pathParameters['id'],
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminUsers,
              builder: (_, _) => const AdminUsersScreen(),
              routes: [
                GoRoute(
                  path: ':uid',
                  builder: (_, state) => AdminUserDetailScreen(
                    uid: state.pathParameters['uid']!,
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminUpdates,
              builder: (_, _) => const AdminUpdatesScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (_, _) => const AdminUpdateFormScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => AdminUpdateFormScreen(
                    updateId: state.pathParameters['id'],
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminSettings,
                builder: (_, _) => const AdminSettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
