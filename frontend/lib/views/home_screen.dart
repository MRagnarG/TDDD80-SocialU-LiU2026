// Home feed showing today or upcoming visible events.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/providers/event_provider.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/home_event_card.dart';

/// Displays today's visible events or the next upcoming alternatives.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Fetches feed dependencies and computes the short home-screen selection.
class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      await context.read<UserProvider>().refreshCurrentUser();
      await context.read<UserProvider>().fetchCurrentUserFriends();
      await context.read<EventProvider>().fetchAllVisibleEvents();
    });
  }

  /// Formats today's date in the ISO-like format stored by [Event].
  String _todayString() {
    final now = DateTime.now();

    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Prioritizes all events today, otherwise limiting the next events to three.
  List<Event> _getEventsToShow(List<Event> events) {
    final today = _todayString();

    // Sort events by date and start time to ensure the feed shows them in the correct order.
    final sorted = [...events]
      ..sort((a, b) {
        final dateCompare = a.date.compareTo(b.date);

        if (dateCompare != 0) return dateCompare;

        return a.startTime.compareTo(b.startTime);
      });

    final todayEvents = sorted.where((event) => event.date == today).toList();

    if (todayEvents.isNotEmpty) return todayEvents;

    return sorted
        .where((event) => event.date.compareTo(today) > 0)
        .take(3)
        .toList();
  }

  /// Refreshes profile, friends, and visible events for pull-to-refresh.
  Future<void> _refresh() async {
    if (!mounted) return;
    await context.read<UserProvider>().refreshCurrentUser();
    if (!mounted) return;
    await context.read<UserProvider>().fetchCurrentUserFriends();
    if (!mounted) return;
    await context.read<EventProvider>().fetchAllVisibleEvents();
  }

  @override
  Widget build(BuildContext context) {
    // Read text and surface colors from the active light/dark theme.
    final theme = Theme.of(context);

    return Consumer2<EventProvider, UserProvider>(
      builder: (context, eventProvider, userProvider, _) {
        final today = _todayString();
        final eventsToShow = _getEventsToShow(eventProvider.events);
        final hasTodayEvents = eventsToShow.any((event) => event.date == today);

        final isLoading = eventProvider.isLoading || userProvider.isLoading;

        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hasTodayEvents ? "Today's events" : 'Upcoming events',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : eventsToShow.isEmpty
                        ? Center(
                            child: Text(
                              'No upcoming events',
                              style: TextStyle(
                                color: context.appMutedText,
                                fontSize: 16,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              children: [
                                // Map the events to HomeEventCards, using a ValueKey that
                                // combines the event id and the user's profile image version to
                                // ensure the card updates when the user's profile image changes.
                                ...eventsToShow.map(
                                  (event) => EventCard(
                                    key: ValueKey(
                                      '${event.id}-${userProvider.profileImageVersion}',
                                    ),
                                    event: event,
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
