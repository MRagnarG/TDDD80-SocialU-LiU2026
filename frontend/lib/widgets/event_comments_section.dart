// Reusable event comments UI for listing, writing, and refreshing comments.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/event_provider.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/repositories/event_repository.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/profile_avatar.dart';

/// Displays an event discussion and provides input for posting a new comment.
class EventCommentsSection extends StatefulWidget {
  final Event event;
  final TextEditingController commentController;
  final bool compact;

  static const Color _commentBlue = Colors.blueAccent;

  const EventCommentsSection({
    super.key,
    required this.event,
    required this.commentController,
    this.compact = false,
  });

  @override
  State<EventCommentsSection> createState() => _EventCommentsSectionState();
}

/// Owns comment scrolling while event refreshes remain provider-managed.
class _EventCommentsSectionState extends State<EventCommentsSection> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.appSurface,
      padding: EdgeInsets.fromLTRB(
        16,
        widget.compact ? 8 : 14,
        10,
        widget.compact ? 8 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comments',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: widget.compact ? 16 : 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: widget.compact ? 4 : 8),
          _commentInput(context),
          SizedBox(height: widget.compact ? 4 : 8),
          Expanded(
            child: widget.event.comments.isEmpty
                ? Center(
                    child: Text(
                      'No comments yet',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
                      ),
                    ),
                  )
                : Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    child: ListView.separated(
                      controller: _scrollController,
                      primary: false,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(right: 6, bottom: 8),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: widget.event.comments.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final c =
                            widget.event.comments[index]
                                as Map<String, dynamic>;
                        return _commentItem(context, c);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// Builds the composer and refreshes the event after a successful post.
  Widget _commentInput(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: widget.commentController,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 12,
            ),
            decoration: InputDecoration(
              hintText: 'Write a comment...',
              hintStyle: TextStyle(color: context.appMutedText),
              fillColor: context.appSurfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: widget.compact ? 6 : 8,
              ),
            ),
          ),
        ),
        SizedBox(width: widget.compact ? 2 : 6),
        IconButton(
          constraints: BoxConstraints.tightFor(
            width: widget.compact ? 34 : 40,
            height: widget.compact ? 34 : 40,
          ),
          icon: Icon(
            Icons.send,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
          onPressed: () async {
            final content = widget.commentController.text.trim();
            if (content.isEmpty) return;

            // Submit the comment, then force-refresh this event to render it.
            final success = await EventRepository.addComment(
              widget.event.id,
              content,
            );

            if (success && context.mounted) {
              widget.commentController.clear();

              await context.read<EventProvider>().getEventById(
                widget.event.id,
                forceRefresh: true,
              );
            } else if (!success && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Failed to add comment')),
              );
            }
          },
        ),
      ],
    );
  }

  /// Renders a comment while resolving its author through the shared cache.
  Widget _commentItem(BuildContext context, Map<String, dynamic> comment) {
    final userProvider = context.read<UserProvider>();

    // Comments may arrive with numeric or string user ids depending on backend data.
    final userId = comment['user_id'] is int
        ? comment['user_id'] as int
        : int.tryParse(comment['user_id'].toString()) ?? -1;

    final cachedUser = userProvider.cachedUserById(userId);

    // Render immediately from cache when possible, otherwise fetch the author.
    return FutureBuilder<User?>(
      initialData: cachedUser,
      future: cachedUser == null ? userProvider.getUserById(userId) : null,
      builder: (context, snapshot) {
        final user = snapshot.data;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: EventCommentsSection._commentBlue.withAlpha(80),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              ProfileAvatar(
                user: user,
                fallbackName: comment['author_name']?.toString(),
                radius: 14,
                backgroundColor: context.appAvatarBackground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment['author_name']?.toString() ??
                          user?.name ??
                          'User',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      comment['content']?.toString() ?? '',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
