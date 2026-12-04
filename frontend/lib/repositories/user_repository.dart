// Maps user, profile, friend, and search calls to backend API endpoints.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/services/api_service.dart';

/// Translates user and friendship endpoints into typed profile operations.
class UserRepository {
  /// Loads accounts that can be displayed in user search.
  static Future<List<User>> fetchUsers() async {
    final data = await ApiService.get('/users');

    // Validate the outer response before parsing individual user objects.
    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected users response.');
    }

    final users = data['users'];
    if (users is! List) {
      return [];
    }

    return users
        .whereType<Map>()
        .map((user) => User.fromJson(Map<String, dynamic>.from(user)))
        .toList();
  }

  /// Loads the currently authenticated user's profile.
  static Future<User> fetchCurrentUser() async {
    final data = await ApiService.get('/user');

    if (data is Map<String, dynamic>) {
      return User.fromJson(data);
    }

    throw Exception('Unexpected current user response.');
  }

  /// Loads a profile used for participant, comment, or conversation labels.
  static Future<User> fetchUserById(int userId) async {
    final data = await ApiService.get('/users/$userId');

    if (data is Map<String, dynamic>) {
      return User.fromJson(data);
    }

    throw Exception('Unexpected user response.');
  }

  /// Loads accepted friends for messaging and relationship displays.
  static Future<List<User>> fetchCurrentUserFriends() async {
    final data = await ApiService.get('/user/friends');

    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected friends response.');
    }

    final friends = data['friends'];
    if (friends is! List) {
      return [];
    }

    return friends
        .whereType<Map>()
        .map((user) => User.fromJson(Map<String, dynamic>.from(user)))
        .toList();
  }

  /// Uploads an avatar as multipart data and returns the updated profile.
  static Future<User> uploadProfilePicture(XFile image) async {
    final token = await ApiService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Not logged in');
    }

    // Profile images need multipart upload instead of the JSON ApiService helpers.
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/user/profile-picture'),
    );

    request.headers['Authorization'] = 'Bearer $token';

    final bytes = await image.readAsBytes();

    // Attach the picked image bytes under the backend's expected "image" field.
    request.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: image.name),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final Map<String, dynamic> data = response.body.isNotEmpty
        ? jsonDecode(response.body) as Map<String, dynamic>
        : <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['error'] ?? 'Could not upload profile picture');
    }

    // Accept both wrapped and direct user payloads to stay compatible with backend responses.
    if (data['user'] is Map<String, dynamic>) {
      return User.fromJson(data['user'] as Map<String, dynamic>);
    }

    if (data.containsKey('id') ||
        data.containsKey('profile_image_url') ||
        data.containsKey('profile_picture_url')) {
      return User.fromJson(data);
    }

    return fetchCurrentUser();
  }

  /// Loads requests split into `incoming` and `outgoing` user collections.
  static Future<Map<String, List<User>>> fetchFriendRequests() async {
    final data = await ApiService.get('/user/friend-requests');

    // Friend requests are returned as separate incoming and outgoing lists.
    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected friend requests response.');
    }

    // The two directional arrays use the same user payload representation.
    List<User> parseUsers(dynamic raw) {
      if (raw is! List) {
        return [];
      }

      return raw
          .whereType<Map>()
          .map((user) => User.fromJson(Map<String, dynamic>.from(user)))
          .toList();
    }

    return {
      'incoming': parseUsers(data['incoming']),
      'outgoing': parseUsers(data['outgoing']),
    };
  }

  /// Sends a friendship request to [userId].
  static Future<bool> sendFriendRequest(int userId) async {
    await ApiService.post('/users/$userId/friend-request', {});
    return true;
  }

  /// Accepts the pending request created by [senderId].
  static Future<bool> acceptFriendRequest(int senderId) async {
    await ApiService.post('/users/$senderId/friend-request/accept', {});
    return true;
  }

  /// Declines the pending request created by [senderId].
  static Future<bool> declineFriendRequest(int senderId) async {
    await ApiService.post('/users/$senderId/friend-request/decline', {});
    return true;
  }

  /// Removes the friendship shared with [userId].
  static Future<bool> removeFriend(int userId) async {
    // Uses the friendship endpoint that removes the relation for both users.
    await ApiService.delete('/users/$userId/friend');
    return true;
  }
}
