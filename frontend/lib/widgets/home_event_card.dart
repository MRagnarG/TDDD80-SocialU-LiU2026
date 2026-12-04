// Reusable event preview card shown in feeds and lists.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/views/event_screen.dart';
import 'package:socialu/widgets/profile_avatar.dart';

/// Home-feed event preview that opens its detail screen when selected.
class EventCard extends StatelessWidget {
  final Event event;

  const EventCard({super.key, required this.event});

  /// Provides an immediately renderable creator label from cached user data.
  String _getCreatorName(UserProvider userProvider) {
    final creator = userProvider.cachedUserById(event.creatorId);

    if (creator == null || creator.name.trim().isEmpty) {
      return 'User ${event.creatorId}';
    }

    return creator.name;
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    // Event cards read active theme colors for both profile modes.
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final creatorName = _getCreatorName(userProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              event.date,
              style: TextStyle(color: context.appMutedText, fontSize: 18),
            ),
            Text(
              '${event.startTime} - ${event.endTime}',
              style: TextStyle(color: context.appMutedText, fontSize: 18),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventScreen(eventId: event.id),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: context.appSurfaceAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.appStrongBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: context.appMutedText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: context.appMutedText),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 64,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ProfileAvatar(
                        user: userProvider.cachedUserById(event.creatorId),
                        fallbackName: creatorName,
                        radius: 22,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        creatorName,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
