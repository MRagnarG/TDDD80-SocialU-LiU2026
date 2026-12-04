/// Frontend event model that normalizes API event payloads for the UI.
class Event {
  final int id;
  final String subject;
  final String description;
  final String date;
  final String startTime;
  final String endTime;
  final String location;
  final int creatorId;
  final List<int> participantIds;
  final List<int> likeIds;
  final List<dynamic> comments;

  Event({
    required this.id,
    required this.subject,
    required this.description,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.creatorId,
    this.participantIds = const [],
    this.likeIds = const [],
    this.comments = const [],
  });

  /// Parses an API event and defaults missing collection fields to empty lists.
  factory Event.fromJson(Map<String, dynamic> json) {
    final participants = json['participant_ids'] ?? json['participants'] ?? [];
    final likes = json['likes'] ?? [];
    final comments = json['comments'] ?? [];

    return Event(
      id: _asInt(json['id']),
      subject: (json['subject'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      startTime: (json['time_start'] ?? '').toString(),
      endTime: (json['time_end'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      creatorId: _asInt(json['creator_id']),
      participantIds: participants is List
          ? participants.map((item) => _asInt(item)).toList()
          : const [],
      likeIds: likes is List
          ? likes.map((item) => _asInt(item)).toList()
          : const [],
      comments: comments is List ? comments : const [],
    );
  }

  /// Converts loosely typed API identifiers into the integer ids used in UI state.
  static int _asInt(dynamic value) {
    if (value is int) return value;
    // Handles cases where the API might return numeric ids as strings.
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
