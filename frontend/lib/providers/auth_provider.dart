// Tracks authentication state, loading state, and auth error messages.
import 'package:flutter/foundation.dart';
import 'package:socialu/services/api_service.dart';
import 'package:socialu/services/auth_service.dart';

/// Exposes session status and user-facing authentication errors to the router.
class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _errorMessage;
  int? _errorStatusCode;

  /// Whether protected application routes may currently be displayed.
  bool get isLoggedIn => _isLoggedIn;

  /// Whether an authentication operation is currently running.
  bool get isLoading => _isLoading;

  /// Most recent authentication error suitable for display in a form.
  String? get errorMessage => _errorMessage;

  /// Whether the latest response should immediately appear as an auth snackbar.
  bool get hasClientAuthError =>
      _errorStatusCode == 400 || _errorStatusCode == 401;

  AuthProvider() {
    _checkLoginStatus();
  }

  /// Validates any stored token when this provider is first created.
  Future<void> _checkLoginStatus() async {
    _isLoading = true;
    notifyListeners();

    _isLoggedIn = await AuthService.isLoggedIn();

    _isLoading = false;
    notifyListeners();
  }

  /// Attempts to sign in and retains backend validation errors for the login UI.
  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    _errorStatusCode = null;
    notifyListeners();

    try {
      final success = await AuthService.login(username, password);

      if (success) {
        _isLoggedIn = true;
      }

      return success;
    } on ApiException catch (e) {
      // Keep backend 400/401 messages available for LoginScreen snackbars.
      _errorMessage = e.message;
      _errorStatusCode = e.statusCode;
      return false;
    } catch (e) {
      // Catch unexpected errors without exposing them to the user.
      _errorMessage = 'Could not log in. Please try again.';
      _errorStatusCode = null;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears the stored session and causes protected routes to redirect to login.
  Future<void> logout() async {
    await AuthService.logout();

    _isLoggedIn = false;
    notifyListeners();
  }

  /// Creates an account without treating registration as a signed-in session.
  Future<bool> register(String username, String password, String email) async {
    _isLoading = true;
    // Register does not log the user in, and stale tokens must not redirect home.
    _isLoggedIn = false;
    _errorMessage = null;
    _errorStatusCode = null;
    notifyListeners();

    try {
      return await AuthService.register(username, password, email);
    } on ApiException catch (e) {
      // Keep backend 400/401 messages available for RegisterScreen snackbars.
      _errorMessage = e.message;
      _errorStatusCode = e.statusCode;
      return false;
    } catch (e) {
      // Catch unexpected errors without exposing them to the user.
      _errorMessage = 'Could not register. Please try again.';
      _errorStatusCode = null;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
