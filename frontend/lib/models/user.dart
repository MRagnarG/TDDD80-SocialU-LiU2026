/// Frontend user model shared by auth, profile, friends, and messages.
class User {
  final int id;
  final String name;
  final String email;
  final String? profilePictureUrl;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.profilePictureUrl,
  });

  /// Builds a user from API data while accepting legacy profile image keys.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.parse(json['id'].toString()),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      profilePictureUrl:
          json['profile_image_url']?.toString() ??
          json['profile_picture_url']?.toString() ??
          json['profilePictureUrl']?.toString(),
    );
  }
}
