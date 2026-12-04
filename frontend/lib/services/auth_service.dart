// Authentication service for login, logout, registration, and token validation.
import 'package:socialu/services/api_service.dart';

/// Performs session-related requests and manages the persisted access token.
class AuthService {
  /// Signs in with credentials and saves the received token on success.
  static Future<bool> login(String username, String password) async {
    // Let ApiException bubble up so the UI can show 400/401 errors in a snackbar.
    final data = await ApiService.post('/user/login', {
      'username': username,
      'password': password,
    });

    // Extract the JWT token from the response
    final token = data['access_token'];
    // If no token is returned, the login failed
    if (token == null) {
      return false;
    }

    // Save the token to secure storage for future authenticated requests
    await ApiService.saveToken(token);
    return true;
  }

  /// Signs out locally by removing the persisted token.
  static Future<void> logout() async {
    await ApiService.deleteToken();
  }

  /// Validates a persisted token against the backend before restoring a session.
  static Future<bool> isLoggedIn() async {
    final token = await ApiService.getToken();

    if (token == null || token.isEmpty) {
      return false;
    }

    try {
      // Validate stored tokens against the backend so deleted databases/stale users log out.
      await ApiService.get('/user');
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        // A 401 means the saved token is no longer usable, so remove it locally.
        await ApiService.deleteToken();
      }

      return false;
    } catch (_) {
      return false;
    }
  }

  /// Creates an account while leaving the caller signed out.
  static Future<bool> register(
    String username,
    String password,
    String email,
  ) async {
    // Registration is public; clear stale tokens before calling the backend.
    await ApiService.deleteToken();

    // Let ApiException bubble up so the UI can show 400/401 errors in a snackbar.
    await ApiService.post('/user/register', {
      'username': username,
      'password': password,
      'email': email,
    });
    return true;
  }
}
