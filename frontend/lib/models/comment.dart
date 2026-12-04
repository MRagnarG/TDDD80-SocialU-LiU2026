/// Frontend comment model for event discussion data returned by the API.
class Comment {
  final int id;
  final int userId;
  final int eventId;
  final String content;
  final String createdAt;

  Comment({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.content,
    required this.createdAt,
  });

  /// Creates a comment from the backend comment representation.
  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'],
      userId: json['user_id'],
      eventId: json['event_id'],
      content: json['content'],
      createdAt: json['created_at'],
    );
  }
}
