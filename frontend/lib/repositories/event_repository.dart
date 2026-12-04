// Maps event-related provider calls to backend API endpoints.
import 'package:socialu/models/event.dart';
import 'package:socialu/services/api_service.dart';

/// Translates event endpoints into typed [Event] instances for providers.
class EventRepository {
  /// Supports both a bare event list and the backend's wrapped list response.
  static List<dynamic> _extractEventList(dynamic data) {
    if (data is List) return data;

    if (data is Map<String, dynamic> && data['events'] is List) {
      return data['events'] as List<dynamic>;
    }

    return const [];
  }

  /// Loads events owned by or directly available to the current user.
  static Future<List<Event>> fetchMyEvents() async {
    final data = await ApiService.get('/events');

    return _extractEventList(
      data,
    ).whereType<Map<String, dynamic>>().map(Event.fromJson).toList();
  }

  /// Loads visible events in the supplied calendar week.
  static Future<List<Event>> getEventsForWeek(int year, int week) async {
    final data = await ApiService.get('/events/week/$year/$week');

    return _extractEventList(
      data,
    ).whereType<Map<String, dynamic>>().map(Event.fromJson).toList();
  }

  /// Loads visible events in the supplied calendar month.
  static Future<List<Event>> getEventsForMonth(int year, int month) async {
    final data = await ApiService.get('/events/month/$year/$month');

    return _extractEventList(
      data,
    ).whereType<Map<String, dynamic>>().map(Event.fromJson).toList();
  }

  /// Creates an event and normalizes the possible creation response shapes.
  static Future<Event> createEvent(Map<String, dynamic> body) async {
    final data = await ApiService.post('/events', body);

    if (data is Map<String, dynamic>) {
      if (data['event'] is Map<String, dynamic>) {
        return Event.fromJson(data['event'] as Map<String, dynamic>);
      }

      final eventId = data['event_id'];
      if (eventId != null) {
        return getEventById(int.parse(eventId.toString()));
      }

      if (data['id'] != null) {
        return Event.fromJson(data);
      }
    }

    throw Exception('Unexpected create event response from backend.');
  }

  /// Deletes the event identified by [eventId].
  static Future<void> deleteEvent(int eventId) async {
    await ApiService.delete('/events/$eventId');
  }

  /// Retrieves the full detail record for one event.
  static Future<Event> getEventById(int eventId) async {
    final data = await ApiService.get('/events/$eventId');

    if (data is Map<String, dynamic>) {
      return Event.fromJson(data);
    }

    throw Exception('Unexpected event response from backend.');
  }

  /// Attempts to join an event, returning false when the request is rejected.
  static Future<bool> joinEvent(int eventId) async {
    try {
      await ApiService.post('/events/$eventId/participate', {});
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Attempts to leave an event, returning false when the request is rejected.
  static Future<bool> leaveEvent(int eventId) async {
    try {
      await ApiService.post('/events/$eventId/leave', {});
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Attempts to add a like to an event.
  static Future<bool> likeEvent(int eventId) async {
    try {
      await ApiService.post('/events/$eventId/like', {});
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Attempts to remove the current user's like from an event.
  static Future<bool> unlikeEvent(int eventId) async {
    try {
      await ApiService.delete('/events/$eventId/like');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Posts [content] as a new comment on an event.
  static Future<bool> addComment(int eventId, String content) async {
    try {
      await ApiService.post('/events/$eventId/comments', {'content': content});
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Loads raw comment payloads rendered by the event comments section.
  static Future<List<dynamic>> getComments(int eventId) async {
    final data = await ApiService.get('/events/$eventId/comments');
    return data is List ? data : [];
  }

  /// Loads events exposed through the signed-in user's friends.
  static Future<List<Event>> fetchFriendsEvents() async {
    final data = await ApiService.get('/events/friends');

    return _extractEventList(
      data,
    ).whereType<Map<String, dynamic>>().map(Event.fromJson).toList();
  }
}
