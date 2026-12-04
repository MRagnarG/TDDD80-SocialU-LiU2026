import 'package:flutter/material.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/message_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/profile_avatar.dart';

/// Selectable contact list with unread badges for portrait and landscape UI.
class MessageContactsPanel extends StatelessWidget {
  final List<User> users;
  final User currentUser;
  final MessageProvider messageProvider;
  final int? selectedUserId;
  final bool vertical;
  final ValueChanged<int> onSelectUser;

  const MessageContactsPanel({
    super.key,
    required this.users,
    required this.currentUser,
    required this.messageProvider,
    required this.selectedUserId,
    required this.vertical,
    required this.onSelectUser,
  });

  @override
  Widget build(BuildContext context) {
    if (vertical) {
      return _buildVertical(context);
    }
    return _buildHorizontal(context);
  }

  /// Builds the compact horizontal contact strip used in portrait layout.
  Widget _buildHorizontal(BuildContext context) {
    return SizedBox(
      height: 92,
      child: users.isEmpty
          ? Center(
              child: Text(
                'No people available yet',
                style: TextStyle(color: context.appMutedText),
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: users.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) =>
                  _horizontalItem(context, users[index]),
            ),
    );
  }

  /// Builds a portrait contact cell and its unread count indicator.
  Widget _horizontalItem(BuildContext context, User user) {
    final unreadCount = messageProvider.unreadMessageCountForConversation(
      currentUserId: currentUser.id,
      otherUserId: user.id,
    );
    final isSelected = user.id == selectedUserId;

    return GestureDetector(
      onTap: () => onSelectUser(user.id),
      child: Container(
        width: 84,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : context.appSurfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : context.appSubtleBorder,
          ),
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ProfileAvatar(
                  user: user,
                  radius: 22,
                  backgroundColor: context.appAvatarBackground,
                ),
                if (unreadCount > 0)
                  _badge(
                    unreadCount,
                    11,
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              user.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the sidebar contact list used when horizontal space is available.
  Widget _buildVertical(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appSubtleBorder),
      ),
      child: users.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No people available yet',
                  style: TextStyle(color: context.appMutedText),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(8),
              itemCount: users.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: context.appSubtleBorder),
              itemBuilder: (context, index) =>
                  _verticalItem(context, users[index]),
            ),
    );
  }

  /// Builds a sidebar row and its unread count indicator.
  Widget _verticalItem(BuildContext context, User user) {
    final unreadCount = messageProvider.unreadMessageCountForConversation(
      currentUserId: currentUser.id,
      otherUserId: user.id,
    );
    final isSelected = user.id == selectedUserId;

    return ListTile(
      onTap: () => onSelectUser(user.id),
      selected: isSelected,
      selectedTileColor: Theme.of(
        context,
      ).colorScheme.primary.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          ProfileAvatar(
            user: user,
            radius: 20,
            backgroundColor: context.appAvatarBackground,
          ),
          if (unreadCount > 0)
            _badge(
              unreadCount,
              10,
              const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            ),
        ],
      ),
      title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  /// Places a compact unread count over a contact avatar.
  Widget _badge(int count, double fontSize, EdgeInsets padding) {
    return Positioned(
      right: -4,
      top: -4,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          count.toString(),
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
