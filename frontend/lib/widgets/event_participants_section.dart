// Reusable event participants sidebar with cached user lookups.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/profile_avatar.dart';

/// Side panel that displays participants and resolves their profile labels.
class EventParticipantsSection extends StatelessWidget {
  final List<int> participantIds;

  const EventParticipantsSection({super.key, required this.participantIds});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.appSurfaceAlt,
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Text(
            'Participants',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: participantIds.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Center(
                      child: Text(
                        'No participants',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.appMutedText,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 14),
                    itemCount: participantIds.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      return _participantItem(context, participantIds[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Builds one participant avatar, fetching its user only when not cached.
  Widget _participantItem(BuildContext context, int participantId) {
    final userProvider = context.read<UserProvider>();
    final cachedUser = userProvider.cachedUserById(participantId);

    // Participant avatars use the shared user cache to avoid repeated requests.
    return FutureBuilder<User?>(
      initialData: cachedUser,
      future: cachedUser == null
          ? userProvider.getUserById(participantId)
          : null,
      builder: (context, snapshot) {
        final user = snapshot.data;

        return Column(
          children: [
            ProfileAvatar(
              user: user,
              fallbackName: 'User $participantId',
              radius: 23,
              backgroundColor: context.appAvatarBackground,
            ),
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                user?.name ?? 'User $participantId',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
