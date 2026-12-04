// Coordinates event loading, creation, likes, comments, and participation state.
import 'package:flutter/material.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/repositories/event_repository.dart';

/// Caches visible events and publishes calendar, detail, and interaction state.
class EventProvider extends ChangeNotifier {
  List<Event> _events = [];
  Map<int, List<Event>> _eventsByDay = {};
  bool _isLoading = false;

  int? _loadedCalendarYear;
  int? _loadedCalendarMonth;

  /// Flat sorted event collection used by feeds and detail screens.
  List<Event> get events => List.unmodifiable(_events);

  /// Events for the loaded month indexed by day number.
  Map<int, List<Event>> get eventsByDay => _eventsByDay;

  /// Whether an event request is in progress.
  bool get isLoading => _isLoading;

  /// Replaces the feed cache with events belonging to the signed-in user.
  Future<void> fetchMyEvents() async {
    _setLoading(true);

    try {
      _events = await EventRepository.fetchMyEvents();
      _sortEvents();
    } finally {
      _setLoading(false);
    }
  }

  /// Replaces the feed cache with events exposed by friends.
  Future<void> fetchFriendsEvents() async {
    _setLoading(true);

    try {
      _events = await EventRepository.fetchFriendsEvents();
      _sortEvents();
    } finally {
      _setLoading(false);
    }
  }

  /// Loads personal and friend events into one de-duplicated feed.
  Future<void> fetchAllVisibleEvents() async {
    _setLoading(true);

    try {
      // Load personal and friends' events separately because backend exposes
      // them as different visibility scopes.
      final myEvents = await EventRepository.fetchMyEvents();
      final friendsEvents = await EventRepository.fetchFriendsEvents();

      // Merge by id so events visible through both scopes are not duplicated.
      final mergedById = <int, Event>{};
      for (final event in myEvents) {
        mergedById[event.id] = event;
      }
      for (final event in friendsEvents) {
        mergedById[event.id] = event;
      }

      // Update the feed with the merged result and sort by date and time.
      _events = mergedById.values.toList();
      _sortEvents();
    } finally {
      _setLoading(false);
    }
  }

  /// Loads a calendar month and indexes its events by day number.
  Future<void> fetchEventsForMonth(int year, int month) async {
    _setLoading(true);

    try {
      _loadedCalendarYear = year;
      _loadedCalendarMonth = month;

      final events = await EventRepository.getEventsForMonth(year, month);
      _eventsByDay = _groupByDay(events, year, month);
      _mergeEvents(events);
    } finally {
      _setLoading(false);
    }
  }

  /// Creates an event and immediately inserts it into relevant local caches.
  Future<Event> createEvent(Map<String, dynamic> body) async {
    _setLoading(true);

    try {
      final event = await EventRepository.createEvent(body);
      _upsertEvent(event);
      return event;
    } finally {
      _setLoading(false);
    }
  }

  /// Gets an event from cache unless [forceRefresh] requests backend state.
  Future<Event> getEventById(int eventId, {bool forceRefresh = false}) async {
    if (!forceRefresh) {
      // Reuse cached detail data unless the caller explicitly needs fresh data.
      final cachedEvent = _findEvent(eventId);
      if (cachedEvent != null) return cachedEvent;
    }

    final event = await EventRepository.getEventById(eventId);
    _upsertEvent(event);
    return event;
  }

  /// Deletes an event and removes it from both feed and calendar collections.
  Future<void> deleteEvent(int eventId) async {
    await EventRepository.deleteEvent(eventId);

    _events.removeWhere((event) => event.id == eventId);

    for (final dayEvents in _eventsByDay.values) {
      dayEvents.removeWhere((event) => event.id == eventId);
    }

    notifyListeners();
  }

  /// Adds [userId] as a participant after the backend confirms the join.
  Future<void> joinEvent(int eventId, int userId) async {
    final joined = await EventRepository.joinEvent(eventId);
    if (!joined) return;

    final event = _findEvent(eventId);

    if (event != null && !event.participantIds.contains(userId)) {
      event.participantIds.add(userId);
      notifyListeners();
    }
  }

  /// Removes [userId] from participants after a successful leave request.
  Future<void> leaveEvent(int eventId, int userId) async {
    final left = await EventRepository.leaveEvent(eventId);
    if (!left) return;

    final event = _findEvent(eventId);

    if (event != null) {
      event.participantIds.remove(userId);
      notifyListeners();
    }
  }

  /// Whether cached event state currently contains [userId] as a participant.
  bool isUserParticipating(int eventId, int userId) {
    final event = _findEvent(eventId);
    return event?.participantIds.contains(userId) ?? false;
  }

  /// Drops event data when the current session or displayed scope changes.
  void clearEvents() {
    _events.clear();
    _eventsByDay.clear();
    _loadedCalendarYear = null;
    _loadedCalendarMonth = null;
    notifyListeners();
  }

  /// Merges a backend result into the feed cache using event ids as keys.
  void _mergeEvents(List<Event> events) {
    // Update existing events by id and append new ones from the backend result.
    for (final event in events) {
      final index = _events.indexWhere((item) => item.id == event.id);

      if (index == -1) {
        _events.add(event);
      } else {
        _events[index] = event;
      }
    }

    _sortEvents();
  }

  /// Updates the flat cache and the loaded month without requiring a refetch.
  void _upsertEvent(Event event) {
    // Keep the flat event list current for feeds and detail screens.
    final index = _events.indexWhere((item) => item.id == event.id);

    if (index == -1) {
      _events.add(event);
    } else {
      _events[index] = event;
    }

    _sortEvents();

    final eventDate = DateTime.tryParse(event.date);

    // Also update the loaded calendar month if this event belongs there.
    final shouldAddToLoadedCalendar =
        eventDate != null &&
        _loadedCalendarYear != null &&
        _loadedCalendarMonth != null &&
        eventDate.year == _loadedCalendarYear &&
        eventDate.month == _loadedCalendarMonth;

    // Update the calendar cache if this event belongs to the currently loaded month.
    if (shouldAddToLoadedCalendar) {
      final dayEvents = _eventsByDay.putIfAbsent(eventDate.day, () => []);
      final dayIndex = dayEvents.indexWhere((item) => item.id == event.id);

      if (dayIndex == -1) {
        dayEvents.add(event);
      } else {
        dayEvents[dayIndex] = event;
      }

      dayEvents.sort(_compareEvents);
    }

    notifyListeners();
  }

  /// Searches both feed and calendar caches for a detail-screen event.
  Event? _findEvent(int eventId) {
    for (final event in _events) {
      if (event.id == eventId) return event;
    }

    for (final dayEvents in _eventsByDay.values) {
      for (final event in dayEvents) {
        if (event.id == eventId) return event;
      }
    }

    return null;
  }

  /// Groups valid events from the requested calendar month by day number.
  Map<int, List<Event>> _groupByDay(List<Event> events, int year, int month) {
    final grouped = <int, List<Event>>{};

    // Ignore malformed dates and events outside the requested month.
    for (final event in events) {
      final eventDate = DateTime.tryParse(event.date);

      if (eventDate == null) continue;
      if (eventDate.year != year || eventDate.month != month) continue;

      // Group events by day number for calendar display.
      grouped.putIfAbsent(eventDate.day, () => []).add(event);
    }

    for (final dayEvents in grouped.values) {
      dayEvents.sort(_compareEvents);
    }

    return grouped;
  }

  void _sortEvents() {
    _events.sort(_compareEvents);
  }

  int _compareEvents(Event a, Event b) {
    final dateCompare = a.date.compareTo(b.date);
    if (dateCompare != 0) return dateCompare;

    return a.startTime.compareTo(b.startTime);
  }

  /// Sets the loading state and notifies listeners to update the UI.
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Replaces visible events, primarily for callers supplying a known list.
  void setEvents(List<Event> events) {
    _events = events;
    _sortEvents();
    notifyListeners();
  }

  /// Adds a local like only after the server accepts the action.
  Future<void> likeEvent(int eventId, int userId) async {
    final liked = await EventRepository.likeEvent(eventId);
    if (!liked) return;

    // Apply the optimistic local change after the backend confirms success.
    final event = _findEvent(eventId);
    if (event != null && !event.likeIds.contains(userId)) {
      event.likeIds.add(userId);
      notifyListeners();
    }
  }

  /// Removes a local like only after the server accepts the action.
  Future<void> unlikeEvent(int eventId, int userId) async {
    final unliked = await EventRepository.unlikeEvent(eventId);
    if (!unliked) return;

    // Remove the local like after the backend confirms success.
    final event = _findEvent(eventId);
    if (event != null) {
      event.likeIds.remove(userId);
      notifyListeners();
    }
  }
}
