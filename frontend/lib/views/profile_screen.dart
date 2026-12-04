// Profile view for account summary, theme switching, avatar, and logout.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/services/api_service.dart';
import 'package:socialu/providers/theme_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/image_picker.dart';
import 'package:socialu/providers/auth_provider.dart';

/// Shows the current account, avatar editing, theme preference, and logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

/// Loads profile state and adapts account controls to the current layout.
class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProvider>().fetchCurrentUser();
    });
  }

  /// Resolves backend avatar paths and adds a version to refresh changed images.
  String? _buildProfileImageUrl(UserProvider userProvider) {
    final imageUrl = userProvider.currentUser?.profilePictureUrl;

    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return null;
    }

    final trimmedUrl = imageUrl.trim();

    final resolvedUrl = trimmedUrl.startsWith('http')
        ? trimmedUrl
        : trimmedUrl.startsWith('/')
        ? '${ApiService.baseUrl}$trimmedUrl'
        : '${ApiService.baseUrl}/$trimmedUrl';

    final separator = resolvedUrl.contains('?') ? '&' : '?';

    return '$resolvedUrl${separator}v=${userProvider.profileImageVersion}';
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    // Theme values make this screen update immediately when the switch changes.
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (userProvider.isLoading) {
      return const SafeArea(child: Center(child: CircularProgressIndicator()));
    }

    final user = userProvider.currentUser;

    if (user == null) {
      return SafeArea(
        child: Center(
          child: Text(
            userProvider.errorMessage ?? 'Could not load user',
            style: TextStyle(color: colorScheme.onSurface),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxWidth > constraints.maxHeight;

            final profileHeader = Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ImagePickerWidget(
                  imageUrl: _buildProfileImageUrl(userProvider),
                  userName: user.name,
                  onPicked: (image) async {
                    await context.read<UserProvider>().uploadProfilePicture(
                      image,
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.email,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: context.appMutedText,
                  ),
                ),
              ],
            );

            final settingsList = Column(
              children: [
                _buildTile(
                  icon: themeProvider.isDarkMode
                      ? Icons.dark_mode
                      : Icons.light_mode,
                  title: 'Dark Mode',
                  trailing: Switch(
                    value: themeProvider.isDarkMode,
                    onChanged: (_) {
                      context.read<ThemeProvider>().toggleTheme();
                    },
                  ),
                  onTap: () {
                    context.read<ThemeProvider>().toggleTheme();
                  },
                ),
                const SizedBox(height: 20),
                _buildTile(
                  icon: Icons.logout,
                  title: 'Logout',
                  iconColor: Colors.red,
                  textColor: Colors.red,
                  onTap: () async {
                    await context.read<AuthProvider>().logout();
                  },
                ),
              ],
            );

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: isLandscape
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: profileHeader),
                            const SizedBox(width: 24),
                            Expanded(child: settingsList),
                          ],
                        )
                      : Column(
                          children: [
                            const SizedBox(height: 16),
                            profileHeader,
                            const SizedBox(height: 32),
                            settingsList,
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Builds a consistent settings action row for theme switching and logout.
  Widget _buildTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
    Widget? trailing,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveIconColor = iconColor ?? colorScheme.onSurface;
    final effectiveTextColor = textColor ?? colorScheme.onSurface;

    return ListTile(
      leading: Icon(icon, color: effectiveIconColor),
      title: Text(
        title,
        style: TextStyle(color: effectiveTextColor, fontSize: 16),
      ),
      trailing:
          trailing ??
          Icon(Icons.arrow_forward_ios, size: 16, color: context.appMutedText),
      onTap: onTap,
    );
  }
}
