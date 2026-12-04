// Event detail view for participation, likes, comments, and opening locations.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/providers/event_provider.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/event_comments_section.dart';
import 'package:socialu/widgets/event_participants_section.dart';
import 'package:url_launcher/url_launcher.dart';

/// Presents one event with participation, likes, comments, and map actions.
class EventScreen extends StatefulWidget {
  final int eventId;

  const EventScreen({super.key, required this.eventId});

  @override
  State<EventScreen> createState() => _EventScreenState();
}

/// Coordinates event refreshes and mutation progress for the detail screen.
class _EventScreenState extends State<EventScreen> {
  bool _isLoading = true;
  bool _isUpdatingParticipation = false;
  bool _isUpdatingLike = false;

  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await context.read<EventProvider>().getEventById(widget.eventId);
      } catch (e) {
        debugPrint('Failed to fetch event: $e');
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  /// Retrieves the displayed event from either provider-owned event cache.
  Event? _findEvent(EventProvider eventProvider) {
    // Check the main event cache first; this covers feed and detail reloads.
    for (final event in eventProvider.events) {
      if (event.id == widget.eventId) return event;
    }

    // Calendar screens store events grouped by day, so search that cache too.
    for (final dayEvents in eventProvider.eventsByDay.values) {
      for (final event in dayEvents) {
        if (event.id == widget.eventId) return event;
      }
    }

    return null;
  }

  /// Joins or leaves the event, then reloads authoritative participant state.
  Future<void> _toggleParticipation({
    required EventProvider eventProvider,
    required Event event,
    required int currentUserId,
  }) async {
    if (_isUpdatingParticipation) return;

    setState(() => _isUpdatingParticipation = true);

    try {
      // Decide whether this tap should join or leave based on current cache.
      final isParticipant = event.participantIds.contains(currentUserId);

      if (isParticipant) {
        await eventProvider.leaveEvent(event.id, currentUserId);
      } else {
        await eventProvider.joinEvent(event.id, currentUserId);
      }

      // Refresh from backend so participant lists stay authoritative after the toggle.
      await eventProvider.getEventById(event.id, forceRefresh: true);
    } catch (e) {
      debugPrint('Failed to update event participation: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update participation')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingParticipation = false);
    }
  }

  /// Adds or removes the current user's like, then refreshes event detail.
  Future<void> _toggleLike({
    required EventProvider eventProvider,
    required Event event,
    required int currentUserId,
  }) async {
    if (_isUpdatingLike) return;

    setState(() => _isUpdatingLike = true);

    try {
      // Toggle the like based on the event snapshot currently rendered.
      final isLiked = event.likeIds.contains(currentUserId);

      if (isLiked) {
        await eventProvider.unlikeEvent(event.id, currentUserId);
      } else {
        await eventProvider.likeEvent(event.id, currentUserId);
      }

      // Reload the event so the like count matches backend state.
      await eventProvider.getEventById(event.id, forceRefresh: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not update like')));
      }
    } finally {
      if (mounted) setState(() => _isUpdatingLike = false);
    }
  }

  /// Opens an address in a platform maps app with a browser-friendly fallback.
  Future<void> _openLocationInMaps(String location) async {
    final safeLocation = location.trim();

    if (safeLocation.isEmpty) {
      return;
    }

    // Google Maps works reliably on web and is the fallback for native platforms.
    final mapsUri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': safeLocation,
    });

    var launched = false;

    // On native platforms, try a geo: URI first for apps that support it,
    //then fall back to the Google Maps URL if that fails or on web.
    if (!kIsWeb) {
      // Do not use geo: on Flutter Web; unsupported schemes can open about:blank.
      final nativeMapsUri = Uri.parse(
        'geo:0,0?q=${Uri.encodeComponent(safeLocation)}',
      );

      launched = await _launchMapsUri(nativeMapsUri);
    }

    launched = launched || await _launchMapsUri(mapsUri);

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open maps for this location')),
      );
    }
  }

  /// Attempts a single map URI and reports whether a handler accepted it.
  Future<bool> _launchMapsUri(Uri uri) async {
    try {
      // Web should use the browser default, while devices can prefer external apps.
      final mode = kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication;

      return await launchUrl(uri, mode: mode);
    } catch (_) {
      // Some platforms reject unsupported map schemes, so callers can fall back.
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventProvider = context.watch<EventProvider>();
    final userProvider = context.watch<UserProvider>();
    final event = _findEvent(eventProvider);

    // While loading, only show a spinner if no cached event can be rendered yet.
    if (_isLoading && event == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Missing or unauthorized event data gets a small fallback with navigation.
    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event')),
        body: const Center(child: Text('Event not found')),
      );
    }

    final int currentUserId = userProvider.currentUser?.id ?? -1;

    // Event actions need a real user id for join, like, and comments.
    if (currentUserId == -1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event')),
        body: const Center(child: Text('Please log in to view event details')),
      );
    }

    final bool isParticipant = event.participantIds.contains(currentUserId);
    final bool isLiked = event.likeIds.contains(currentUserId);
    return Scaffold(
      appBar: AppBar(
        title: Text(event.subject.trim().isEmpty ? 'Event' : event.subject),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final participantsPanelWidth = constraints.maxWidth < 420
                ? 84.0
                : 96.0;
            final isCompactHeight = constraints.maxHeight < 430;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 980,
                  maxHeight: constraints.maxHeight,
                ),
                child: SizedBox(
                  height: constraints.maxHeight,
                  child: Container(
                    margin: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.appSubtleBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _eventHeader(event, compact: isCompactHeight),
                        _eventActions(
                          event: event,
                          isParticipant: isParticipant,
                          isLiked: isLiked,
                          compact: isCompactHeight,
                          onJoinTap: () => _toggleParticipation(
                            eventProvider: eventProvider,
                            event: event,
                            currentUserId: currentUserId,
                          ),
                          onLikeTap: () => _toggleLike(
                            eventProvider: eventProvider,
                            event: event,
                            currentUserId: currentUserId,
                          ),
                        ),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: EventCommentsSection(
                                  event: event,
                                  commentController: _commentController,
                                  compact: isCompactHeight,
                                ),
                              ),
                              SizedBox(
                                width: participantsPanelWidth,
                                child: EventParticipantsSection(
                                  participantIds: event.participantIds,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Builds event metadata, reducing vertical space for short viewports.
  Widget _eventHeader(Event event, {required bool compact}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, compact ? 8 : 16, 16, compact ? 8 : 12),
      color: context.appSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            Text(
              event.subject.trim().isEmpty ? 'Event name' : event.subject,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(compact ? 8 : 12),
            decoration: BoxDecoration(
              color: context.appSurfaceAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.appSubtleBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _eventInfoLine('Date', event.date, compact: compact),
                _eventInfoLine(
                  'Time',
                  '${event.startTime} - ${event.endTime}',
                  compact: compact,
                ),
                _eventInfoLine(
                  'Location',
                  event.location,
                  compact: compact,
                  onTap: () => _openLocationInMaps(event.location),
                ),
                _eventInfoLine(
                  'Description',
                  event.description,
                  compact: compact,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Renders one metadata field and optionally makes its value actionable.
  Widget _eventInfoLine(
    String label,
    String value, {
    bool compact = false,
    VoidCallback? onTap,
  }) {
    final safeValue = value.trim().isEmpty ? '-' : value.trim();
    final canTap = onTap != null && value.trim().isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;

    final content = RichText(
      maxLines: label == 'Description' ? (compact ? 1 : 3) : 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: TextStyle(
          color: canTap ? colorScheme.primary : colorScheme.onSurface,
          fontSize: compact ? 12 : 13,
          height: 1.15,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: safeValue,
            style: TextStyle(
              decoration: canTap ? TextDecoration.underline : null,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4 : 8),
      child: canTap ? InkWell(onTap: onTap, child: content) : content,
    );
  }

  /// Renders join and like controls while their respective request is pending.
  Widget _eventActions({
    required Event event,
    required bool isParticipant,
    required bool isLiked,
    required bool compact,
    required VoidCallback onJoinTap,
    required VoidCallback onLikeTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 0, 16, compact ? 6 : 12),
      child: Row(
        children: [
          ElevatedButton(
            onPressed: _isUpdatingParticipation ? null : onJoinTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: compact ? 7 : 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              isParticipant ? 'Leave Event' : 'Join Event',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: _isUpdatingLike ? null : onLikeTap,
            icon: Icon(
              isLiked ? Icons.favorite : Icons.favorite_border,
              color: isLiked ? Colors.redAccent : context.appMutedText,
            ),
          ),
          Text(
            '${event.likeIds.length}',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
