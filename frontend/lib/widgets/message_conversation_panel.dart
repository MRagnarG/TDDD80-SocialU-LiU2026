import 'package:flutter/material.dart';
import 'package:socialu/models/message.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/message_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/profile_avatar.dart';

/// Message thread view with header, bubbles, errors, and composer actions.
class MessageConversationPanel extends StatelessWidget {
  final User? selectedUser;
  final List<Message> selectedConversation;
  final User currentUser;
  final MessageProvider messageProvider;
  final TextEditingController composerController;
  final String Function(String value) formatTimestamp;
  final VoidCallback onSendMessage;

  const MessageConversationPanel({
    super.key,
    required this.selectedUser,
    required this.selectedConversation,
    required this.currentUser,
    required this.messageProvider,
    required this.composerController,
    required this.formatTimestamp,
    required this.onSendMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appSubtleBorder),
      ),
      child: selectedUser == null
          ? Center(
              child: Text(
                'Choose someone to start messaging',
                style: TextStyle(color: context.appMutedText),
              ),
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: context.appSubtleBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      ProfileAvatar(
                        user: selectedUser,
                        radius: 20,
                        backgroundColor: context.appAvatarBackground,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          selectedUser!.name,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: selectedConversation.isEmpty
                      ? Center(
                          child: Text(
                            'No messages yet',
                            style: TextStyle(color: context.appMutedText),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: selectedConversation.length,
                          itemBuilder: (context, index) {
                            final message = selectedConversation[index];
                            // Outgoing messages use the primary color and align right.
                            final isMine = message.senderId == currentUser.id;

                            return Align(
                              alignment: isMine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                constraints: const BoxConstraints(
                                  maxWidth: 280,
                                ),
                                decoration: BoxDecoration(
                                  color: isMine
                                      ? Theme.of(context).colorScheme.primary
                                      : context.appSurfaceAlt,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message.content,
                                      style: TextStyle(
                                        color: isMine
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.onPrimary
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurface,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      formatTimestamp(message.createdAt),
                                      style: TextStyle(
                                        color: isMine
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .onPrimary
                                                  .withValues(alpha: 0.75)
                                            : context.appMutedText,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (messageProvider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        messageProvider.errorMessage!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: composerController,
                          minLines: 1,
                          maxLines: 4,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Write a message',
                            hintStyle: TextStyle(color: context.appMutedText),
                            fillColor: context.appSurfaceAlt,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        onPressed: onSendMessage,
                        style: IconButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onPrimary,
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
