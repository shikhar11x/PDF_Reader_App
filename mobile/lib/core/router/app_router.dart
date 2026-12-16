import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/admin_home_screen.dart';
import '../../features/auth/data/auth_providers.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/home/presentation/user_home_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';

class AppRoutes {
  AppRoutes._();
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const admin = '/admin';

  /// Screens a signed-out user may see.
  static const publicRoutes = {login, register, forgotPassword};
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

      // 1. Still checking whether someone is signed in.
      if (auth.isLoading) return AppRoutes.splash;

      // 2. Signed out: only public screens are allowed.
      final user = auth.value;
      if (user == null) {
        return isPublic ? null : AppRoutes.login;
      }

      // 3. Signed in: wait for the role from Firestore.
      final role = ref.read(userRoleProvider);
      if (role.isLoading) return AppRoutes.splash;

      // If the role lookup fails, fall back to a normal user.
      // (Rules still block any admin operation.)
      final isAdmin = role.value == UserRole.admin;
      final target = isAdmin ? AppRoutes.admin : AppRoutes.home;

      if (location == AppRoutes.splash || isPublic) return target;
      if (location == AppRoutes.admin && !isAdmin) return AppRoutes.home;
      if (location == AppRoutes.home && isAdmin) return AppRoutes.admin;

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
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const UserHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (_, _) => const AdminHomeScreen(),
      ),
    ],
  );
});