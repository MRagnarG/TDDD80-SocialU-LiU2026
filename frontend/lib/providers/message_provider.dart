// Coordinates message loading, sending, deletion, and unread state.
import 'package:flutter/material.dart';
import 'package:socialu/models/message.dart';
import 'package:socialu/repositories/message_repossitory.dart';

/// Maintains the local message cache and read-state updates for chat screens.
class MessageProvider extends ChangeNotifier {
  List<Message> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;

  /// Cached message records used to derive individual conversations.
  List<Message> get messages => _messages;

  /// Whether the complete inbox is being fetched.
  bool get isLoading => _isLoading;

  /// Most recent messaging error for inline display in the thread panel.
  String? get errorMessage => _errorMessage;

  /// Loads all conversations available to the current user.
  Future<void> fetchMessages() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _messages = await MessageRepository.fetchMessages();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes one conversation while preserving cached messages for others.
  Future<void> refreshThread(int userId) async {
    _errorMessage = null;
    notifyListeners();

    try {
      // Replace only this conversation, keeping messages from other threads cached.
      final thread = await MessageRepository.fetchThread(userId);
      final otherMessages = _messages.where((message) {
        return message.senderId != userId && message.recipientId != userId;
      });
      // Merge the updated thread with other cached messages and sort by date.
      // Here, ... means we create a new list with the thread messages followed by the other
      // messages, and then we sort the combined list by the createdAt timestamp.
      _messages = [...otherMessages, ...thread]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Sends a message and inserts the backend-created record into local state.
  Future<Message?> sendMessage({
    required int recipientId,
    required String content,
    String? subject,
  }) async {
    _errorMessage = null;
    notifyListeners();

    try {
      // Add the server-created message so ids and timestamps come from backend.
      final message = await MessageRepository.sendMessage(
        recipientId: recipientId,
        content: content,
        subject: subject,
      );
      _messages = [..._messages, message]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      notifyListeners();
      return message;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Records a read receipt remotely before updating the cached message.
  Future<void> markAsRead(int messageId, int userId) async {
    final messageIndex = _messages.indexWhere(
      (message) => message.id == messageId,
    );
    if (messageIndex == -1 || _messages[messageIndex].isReadBy(userId)) {
      return;
    }

    try {
      // Update backend first, then mirror the read state locally.
      await MessageRepository.markAsRead(messageId);
      _messages[messageIndex].markAsRead(userId);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Returns incoming unread messages from one conversation partner.
  int unreadMessageCountForConversation({
    required int currentUserId,
    required int otherUserId,
  }) {
    // Count only messages sent by the selected user to the current user.
    return _messages.where((message) {
      return message.recipientId == currentUserId &&
          message.senderId == otherUserId &&
          !message.isReadBy(currentUserId);
    }).length;
  }

  /// Returns the chronological two-way thread with [otherUserId].
  List<Message> conversationWith({
    required int currentUserId,
    required int otherUserId,
  }) {
    // A conversation includes messages sent in either direction between users.
    final conversation = _messages.where((message) {
      final sentToOther =
          message.senderId == currentUserId &&
          message.recipientId == otherUserId;
      final receivedFromOther =
          message.senderId == otherUserId &&
          message.recipientId == currentUserId;
      return sentToOther || receivedFromOther;
    }).toList();

    conversation.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return conversation;
  }
}
