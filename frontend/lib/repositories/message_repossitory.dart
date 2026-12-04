// Maps message-related provider calls to backend API endpoints.
import 'package:socialu/models/message.dart';
import 'package:socialu/services/api_service.dart';

/// Translates messaging endpoints into typed message and thread operations.
class MessageRepository {
  /// Fetches all messages visible in the signed-in user's inbox.
  static Future<List<Message>> fetchMessages() async {
    final data = await ApiService.get('/messages');

    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected messages response.');
    }

    final messages = data['messages'];
    if (messages is! List) {
      return [];
    }

    return messages
        .whereType<Map>()
        .map((message) => Message.fromJson(Map<String, dynamic>.from(message)))
        .toList();
  }

  /// Fetches the two-way thread shared with [userId].
  static Future<List<Message>> fetchThread(int userId) async {
    final data = await ApiService.get('/messages/user/$userId');

    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected thread response.');
    }

    final messages = data['messages'];
    if (messages is! List) {
      return [];
    }

    return messages
        .whereType<Map>()
        .map((message) => Message.fromJson(Map<String, dynamic>.from(message)))
        .toList();
  }

  /// Sends text to [recipientId] and returns the created backend message.
  static Future<Message> sendMessage({
    required int recipientId,
    required String content,
    String? subject,
  }) async {
    final body = <String, dynamic>{
      'recipient_id': recipientId,
      'content': content,
    };

    if (subject != null && subject.trim().isNotEmpty) {
      body['subject'] = subject.trim();
    }

    final data = await ApiService.post('/messages', body);

    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected send message response.');
    }

    return Message.fromJson(data);
  }

  /// Marks one incoming message as read by the current user.
  static Future<void> markAsRead(int messageId) async {
    await ApiService.post('/messages/$messageId/read', {});
  }

  /// Deletes a message through the authenticated API.
  static Future<void> deleteMessage(int messageId) async {
    await ApiService.delete('/messages/$messageId');
  }
}
