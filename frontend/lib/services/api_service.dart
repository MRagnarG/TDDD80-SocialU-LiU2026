// Shared HTTP client for API calls, token headers, and response errors.
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the HTTP status code together with the backend error message.
class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

/// A service class for handling API requests and responses, including token management and error handling.
class ApiService {
  static const String baseUrl = "http://localhost:5000";

  static const FlutterSecureStorage secureStorage = FlutterSecureStorage();

  static const String _jwtTokenKey = 'jwt_token';

  /// Reads the stored JWT, if a session has previously been created.
  static Future<String?> getToken() async {
    return await secureStorage.read(key: _jwtTokenKey);
  }

  /// Persists [token] for subsequent authenticated HTTP requests.
  static Future<void> saveToken(String token) async {
    await secureStorage.write(key: _jwtTokenKey, value: token);
  }

  /// Removes local session credentials, for example when signing out.
  static Future<void> deleteToken() async {
    await secureStorage.delete(key: _jwtTokenKey);
  }

  /// Builds JSON request headers and attaches authorization when available.
  static Future<Map<String, String>> getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /* ---------------------------- GET, POST, DELETE --------------------------- */

  /// Performs an authenticated GET request against an API [endpoint].
  static Future<dynamic> get(String endpoint) async {
    final response = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: await getHeaders(),
    );
    return handleResponse(response);
  }

  /// Encodes [body] as JSON and posts it to an API [endpoint].
  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: await getHeaders(),
      body: jsonEncode(body),
    );
    return handleResponse(response);
  }

  /// Performs an authenticated DELETE request against an API [endpoint].
  static Future<dynamic> delete(String endpoint) async {
    final response = await http.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: await getHeaders(),
    );
    return handleResponse(response);
  }

  /* ---------------------------- RESPONSE HANDLING --------------------------- */

  /// Extracts backend error text consistently for form snackbar messages.
  static String _errorMessageFromBody(dynamic body, String fallback) {
    if (body is Map) {
      return (body['error'] ?? body['msg'] ?? fallback).toString();
    }

    if (body is String && body.trim().isNotEmpty) {
      return body;
    }

    return fallback;
  }

  /// Decodes successful responses and throws status-aware API failures.
  static dynamic handleResponse(http.Response response) {
    dynamic body;

    // Decode JSON when possible, but keep plain text errors readable.
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } catch (e) {
        body = response.body;
      }
    }

    switch (response.statusCode) {
      case 200:
      case 201:
        return body ?? true;

      case 400:
        // Keep validation errors specific so forms can show backend messages.
        throw ApiException(
          response.statusCode,
          _errorMessageFromBody(body, 'Bad request'),
        );

      case 401:
        // Preserve unauthorized state for login/register snackbar handling.
        throw ApiException(
          response.statusCode,
          _errorMessageFromBody(body, 'Not logged in'),
        );

      case 404:
        throw ApiException(response.statusCode, 'Not found');

      default:
        throw ApiException(
          response.statusCode,
          'Error: ${response.statusCode}',
        );
    }
  }
}
