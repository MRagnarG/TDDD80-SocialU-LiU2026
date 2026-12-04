// Reusable profile avatar that renders local or remote profile images.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/services/api_service.dart';

/// Renders a user's remote avatar or a readable initial as fallback.
class ProfileAvatar extends StatelessWidget {
  final User? user;
  final String? fallbackName;
  final double radius;
  final Color backgroundColor;
  final Color foregroundColor;
  final double? fontSize;
  final double? iconSize;

  const ProfileAvatar({
    super.key,
    required this.user,
    this.fallbackName,
    this.radius = 20,
    this.backgroundColor = const Color(0x1FFFFFFF),
    this.foregroundColor = Colors.white,
    this.fontSize,
    this.iconSize,
  });

  /// Resolves relative backend paths and cache-busts the current user's avatar.
  String? _buildImageUrl(UserProvider userProvider) {
    final imageUrl = user?.profilePictureUrl;

    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return null;
    }

    final trimmedUrl = imageUrl.trim();
    final resolvedUrl = trimmedUrl.startsWith('http')
        ? trimmedUrl
        : trimmedUrl.startsWith('/')
        ? '${ApiService.baseUrl}$trimmedUrl'
        : '${ApiService.baseUrl}/$trimmedUrl';

    if (userProvider.currentUser?.id != user?.id) {
      return resolvedUrl;
    }

    final separator = resolvedUrl.contains('?') ? '&' : '?';
    return '$resolvedUrl${separator}v=${userProvider.profileImageVersion}';
  }

  /// Chooses the first visible character when no network image can be shown.
  String _placeholderText() {
    final name = (user?.name ?? fallbackName ?? '').trim();
    if (name.isEmpty) {
      return '?';
    }
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final imageUrl = _buildImageUrl(userProvider);

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
      child: imageUrl == null
          ? Text(
              _placeholderText(),
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.bold,
                fontSize: fontSize ?? radius * 0.75,
              ),
            )
          : null,
    );
  }
}
