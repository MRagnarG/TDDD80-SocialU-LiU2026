// Defines guarded app routes and redirects based on authentication state.
import 'package:socialu/router/app_routes.dart';
import 'package:socialu/main_screen.dart';
import 'package:socialu/providers/auth_provider.dart';
import 'package:socialu/views/login_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:socialu/views/register_screen.dart';

/// Creates protected application routes that react to authentication changes.
GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    // Start on Login while AuthProvider validates any saved token, so protected
    // home widgets do not call the backend with a stale token after DB resets.
    initialLocation: AppRoutes.login,
    refreshListenable: authProvider,
    redirect: (context, state) {
      if (authProvider.isLoading) {
        return null;
      }

      final loggedIn = authProvider.isLoggedIn;
      final loggingIn = state.matchedLocation == AppRoutes.login;
      final registering = state.matchedLocation == AppRoutes.register;

      if (!loggedIn && !loggingIn && !registering) {
        return AppRoutes.login;
      }

      if (loggedIn && (loggingIn || registering)) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        // Guarded home route that requires authentication to access the main screen.
        path: AppRoutes.home,
        builder: (context, state) => const MainScreen(),
      ),
      GoRoute(
        // Unprotected routes for login and registration forms.
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        // Unprotected registration route that does not log the user in after creating an account.
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
    ],
  );
}
