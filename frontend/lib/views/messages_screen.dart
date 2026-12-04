// Messages view for friend conversations and chat actions.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/message.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/message_provider.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/views/users_search_screen.dart';
import 'package:socialu/widgets/message_contacts_panel.dart';
import 'package:socialu/widgets/message_conversation_panel.dart';
import 'package:socialu/widgets/messages_header.dart';

/// Displays friend conversations and coordinates composing and read receipts.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

/// Loads conversation state and selects the active friend across layouts.
class _MessagesScreenState extends State<MessagesScreen> {
  final TextEditingController _composerController = TextEditingController();
  List<User> _users = [];
  int? _selectedUserId;
  bool _isBootstrapping = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMessagesData();
    });
  }

  @override
  void dispose() {
    _composerController.dispose();
    super.dispose();
  }

  /// Loads identity, messages, and friends before choosing an initial thread.
  Future<void> _loadMessagesData() async {
    final userProvider = context.read<UserProvider>();
    final messageProvider = context.read<MessageProvider>();

    // Show a loading state while fetching the current user, messages, and friends,
    // because all are needed to determine which conversation to show initially.
    setState(() {
      _isBootstrapping = true;
    });

    // Load the identity and message list first, because both are needed to
    // decide which friend conversation should be selected.
    await userProvider.fetchCurrentUser();
    await messageProvider.fetchMessages();

    try {
      // Fetch friends after the current user so the list can exclude myself.
      final users = await userProvider.fetchCurrentUserFriends();
      final currentUserId = userProvider.currentUser?.id;

      if (!mounted) {
        return;
      }

      final filteredUsers = users
          .where((user) => user.id != currentUserId)
          .toList();

      final selectedUserId = _pickInitialUser(
        currentUserId: currentUserId,
        users: filteredUsers,
        messages: messageProvider.messages,
      );

      // Store the visible friend list and selected conversation together so
      // the UI does not briefly show a mismatched contact/thread.
      setState(() {
        _users = filteredUsers;
        _selectedUserId = selectedUserId;
        _isBootstrapping = false;
      });

      // Once the active thread is known, mark its unread messages as read.
      await _markConversationAsRead();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isBootstrapping = false;
      });
    }
  }

  /// Prefers the friend from the latest conversation when selecting a thread.
  int? _pickInitialUser({
    required int? currentUserId,
    required List<User> users,
    required List<Message> messages,
  }) {
    if (users.isEmpty || currentUserId == null) {
      return null;
    }

    // Only friends can be selected, even if old messages exist with others.
    final friendIds = users.map((user) => user.id).toSet();

    final conversations = messages.where(
      (message) =>
          message.senderId == currentUserId ||
          message.recipientId == currentUserId,
    );

    if (conversations.isNotEmpty) {
      // Prefer the friend from the most recent conversation over the first name.
      final latest = [...conversations]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      for (final message in latest) {
        final otherUserId = message.senderId == currentUserId
            ? message.recipientId
            : message.senderId;

        if (friendIds.contains(otherUserId)) {
          return otherUserId;
        }
      }
    }

    return users.first.id;
  }

  /// Selects a contact, refreshes its thread, and clears incoming unread state.
  Future<void> _selectUser(int userId) async {
    setState(() {
      _selectedUserId = userId;
    });

    await context.read<MessageProvider>().refreshThread(userId);
    await _markConversationAsRead();
  }

  /// Marks unread incoming messages in only the open conversation as read.
  Future<void> _markConversationAsRead() async {
    final currentUserId = context.read<UserProvider>().currentUser?.id;
    final selectedUserId = _selectedUserId;

    if (currentUserId == null || selectedUserId == null) {
      return;
    }

    final provider = context.read<MessageProvider>();
    // Narrow unread messages to the currently open conversation only.
    final unreadMessages = provider
        .conversationWith(
          currentUserId: currentUserId,
          otherUserId: selectedUserId,
        )
        .where((message) {
          return message.recipientId == currentUserId &&
              !message.isReadBy(currentUserId);
        })
        .toList();

    // Mark each message individually because the backend stores read state per message.
    for (final message in unreadMessages) {
      await provider.markAsRead(message.id, currentUserId);
    }
  }

  /// Sends non-empty composer text and reloads the selected server thread.
  Future<void> _sendMessage() async {
    final currentUserId = context.read<UserProvider>().currentUser?.id;
    final selectedUserId = _selectedUserId;
    final content = _composerController.text.trim();

    if (currentUserId == null || selectedUserId == null || content.isEmpty) {
      return;
    }

    // Send first, then refresh the thread so server timestamps/read state are current.
    final provider = context.read<MessageProvider>();
    final message = await provider.sendMessage(
      recipientId: selectedUserId,
      content: content,
    );

    if (message == null || !mounted) {
      return;
    }

    _composerController.clear();
    await provider.refreshThread(selectedUserId);
    setState(() {});
  }

  /// Converts a backend timestamp into the local short display format.
  String _formatTimestamp(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      return '';
    }

    return DateFormat('MMM d, HH:mm').format(parsed.toLocal());
  }

  /// Orders contacts by recent activity, then by name when no messages exist.
  List<User> _sortedUsers(
    List<User> users,
    List<Message> messages,
    int currentUserId,
  ) {
    final latestByUser = <int, Message>{};

    // Build a lookup with the newest message for each conversation partner.
    for (final message in messages) {
      final otherUserId = message.senderId == currentUserId
          ? message.recipientId
          : message.senderId;

      final previous = latestByUser[otherUserId];
      if (previous == null ||
          message.createdAt.compareTo(previous.createdAt) > 0) {
        latestByUser[otherUserId] = message;
      }
    }

    // Conversations with recent messages come first; users without messages
    // remain visible and fall back to alphabetical order.
    final sorted = [...users];
    sorted.sort((a, b) {
      final aMessage = latestByUser[a.id];
      final bMessage = latestByUser[b.id];

      if (aMessage != null && bMessage != null) {
        return bMessage.createdAt.compareTo(aMessage.createdAt);
      }
      if (aMessage != null) {
        return -1;
      }
      if (bMessage != null) {
        return 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return sorted;
  }

  /// Opens friendship management and refreshes available contacts on return.
  Future<void> _openUsersSearch() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => UsersSearchScreen(
          currentUserId: context.read<UserProvider>().currentUser?.id,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    await _loadMessagesData();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final messageProvider = context.watch<MessageProvider>();
    // Message panels and bubbles use semantic colors from the active theme.
    final currentUser = userProvider.currentUser;

    if (_isBootstrapping ||
        userProvider.isLoading ||
        messageProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (currentUser == null) {
      return Scaffold(
        body: Center(
          child: Text(
            userProvider.errorMessage ?? 'Could not load messages.',
            style: TextStyle(color: context.appMutedText),
          ),
        ),
      );
    }

    final sortedUsers = _sortedUsers(
      _users,
      messageProvider.messages,
      currentUser.id,
    );
    final selectedUser = sortedUsers
        .where((user) => user.id == _selectedUserId)
        .firstOrNull;
    final selectedConversation = selectedUser == null
        ? <Message>[]
        : messageProvider.conversationWith(
            currentUserId: currentUser.id,
            otherUserId: selectedUser.id,
          );

    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: isLandscape
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 280,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MessagesHeader(onAddUser: _openUsersSearch),
                          const SizedBox(height: 16),
                          Expanded(
                            child: MessageContactsPanel(
                              users: sortedUsers,
                              currentUser: currentUser,
                              messageProvider: messageProvider,
                              selectedUserId: _selectedUserId,
                              vertical: true,
                              onSelectUser: _selectUser,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: MessageConversationPanel(
                        selectedUser: selectedUser,
                        selectedConversation: selectedConversation,
                        currentUser: currentUser,
                        messageProvider: messageProvider,
                        composerController: _composerController,
                        formatTimestamp: _formatTimestamp,
                        onSendMessage: _sendMessage,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MessagesHeader(onAddUser: _openUsersSearch),
                    const SizedBox(height: 16),
                    MessageContactsPanel(
                      users: sortedUsers,
                      currentUser: currentUser,
                      messageProvider: messageProvider,
                      selectedUserId: _selectedUserId,
                      vertical: false,
                      onSelectUser: _selectUser,
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: MessageConversationPanel(
                        selectedUser: selectedUser,
                        selectedConversation: selectedConversation,
                        currentUser: currentUser,
                        messageProvider: messageProvider,
                        composerController: _composerController,
                        formatTimestamp: _formatTimestamp,
                        onSendMessage: _sendMessage,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Nullable lookup helper for a selected user that may no longer exist.
extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
