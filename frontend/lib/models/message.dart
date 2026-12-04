/// Frontend message model for chat data returned by the API.
class Message {
  final int id;
  final int senderId;
  final int recipientId;
  final String content;
  final String? subject;
  final String createdAt;
  final List<int> readByUserIds;

  Message({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.content,
    required this.createdAt,
    this.subject,
    List<int>? readByUserIds,
  }) : readByUserIds = readByUserIds ?? [];

  /// Parses a message and normalizes the flexible `read_by` response format.
  factory Message.fromJson(Map<String, dynamic> json) {
    final readBy = json['read_by'];

    return Message(
      id: int.parse(json['id'].toString()),
      senderId: int.parse(json['user_id'].toString()),
      recipientId: int.parse(json['recipient_id'].toString()),
      content: json['content']?.toString() ?? '',
      subject: json['subject']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      readByUserIds: readBy is List
          ? readBy
                // Handles cases where `read_by` might be a list of user ids or a list of objects with an `id` field.
                .map((item) {
                  if (item is Map<String, dynamic>) {
                    return int.tryParse(item['id'].toString());
                  }
                  return int.tryParse(item.toString());
                })
                .whereType<int>()
                .toList()
          : <int>[],
    );
  }

  /// Whether the backend or local state has recorded that [userId] read it.
  bool isReadBy(int userId) => readByUserIds.contains(userId);

  /// Adds a local read receipt after a successful read request.
  void markAsRead(int userId) {
    if (!readByUserIds.contains(userId)) {
      readByUserIds.add(userId);
    }
  }
}
