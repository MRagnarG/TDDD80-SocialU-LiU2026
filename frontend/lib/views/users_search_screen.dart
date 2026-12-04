// User search view for adding, accepting, declining, and removing friends.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/providers/user_provider.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/widgets/profile_avatar.dart';

/// Searches accounts and exposes actions for each friendship state.
class UsersSearchScreen extends StatefulWidget {
  final int? currentUserId;

  const UsersSearchScreen({super.key, this.currentUserId});

  @override
  State<UsersSearchScreen> createState() => _UsersSearchScreenState();
}

/// Maintains relationship lists, filtering, and pending per-user mutations.
class _UsersSearchScreenState extends State<UsersSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;

  List<User> _allUsers = [];
  List<User> _friends = [];
  List<User> _incomingRequests = [];
  List<User> _outgoingRequests = [];

  final Set<int> _workingUserIds = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int? get _currentUserId {
    return widget.currentUserId ?? context.read<UserProvider>().currentUser?.id;
  }

  Set<int> get _friendIds {
    return _friends.map((user) => user.id).toSet();
  }

  Set<int> get _incomingRequestIds {
    return _incomingRequests.map((user) => user.id).toSet();
  }

  Set<int> get _outgoingRequestIds {
    return _outgoingRequests.map((user) => user.id).toSet();
  }

  /// Loads user and relationship collections needed for available actions.
  Future<void> _loadUsers() async {
    final userProvider = context.read<UserProvider>();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Ensure current user is known before filtering myself out of results.
      if (userProvider.currentUser == null) {
        await userProvider.fetchCurrentUser();
      }

      // Load users, friendships, and pending requests before rendering actions.
      final users = await userProvider.fetchUsers();
      final friends = await userProvider.fetchCurrentUserFriends();

      await userProvider.fetchFriendRequests();

      if (!mounted) return;

      setState(() {
        _allUsers = users;
        _friends = friends;
        _incomingRequests = userProvider.incomingFriendRequests;
        _outgoingRequests = userProvider.outgoingFriendRequests;
        _workingUserIds.clear();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _workingUserIds.clear();
        _isLoading = false;
      });
    }
  }

  /// Returns filtered users ordered by actionable relationship state.
  List<User> get _visibleUsers {
    final currentUserId = _currentUserId;
    final query = _searchController.text.trim().toLowerCase();

    // Filter out myself, then apply the current search text to name or email.
    final users = _allUsers.where((user) {
      if (currentUserId != null && user.id == currentUserId) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }

      return user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query);
    }).toList();

    // Sort by relationship state first so actionable users appear at the top.
    users.sort((a, b) {
      final aIsFriend = _friendIds.contains(a.id);
      final bIsFriend = _friendIds.contains(b.id);

      if (aIsFriend && !bIsFriend) return -1;
      if (!aIsFriend && bIsFriend) return 1;

      final aIncoming = _incomingRequestIds.contains(a.id);
      final bIncoming = _incomingRequestIds.contains(b.id);

      if (aIncoming && !bIncoming) return -1;
      if (!aIncoming && bIncoming) return 1;

      final aOutgoing = _outgoingRequestIds.contains(a.id);
      final bOutgoing = _outgoingRequestIds.contains(b.id);

      if (aOutgoing && !bOutgoing) return -1;
      if (!aOutgoing && bOutgoing) return 1;

      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return users;
  }

  /// Runs one relationship mutation and reloads all derived list state.
  Future<void> _runUserAction({
    required User user,
    required Future<bool> Function() action,
    required String successMessage,
    required String errorMessage,
  }) async {
    if (_workingUserIds.contains(user.id)) return;

    setState(() {
      _workingUserIds.add(user.id);
    });

    // Friend actions all reload the same relationship lists after success.
    final success = await action();

    if (!mounted) return;

    if (success) {
      await _loadUsers();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } else {
      setState(() {
        _workingUserIds.remove(user.id);
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }

  /// Initiates a pending friend request for [user].
  Future<void> _sendFriendRequest(User user) async {
    await _runUserAction(
      user: user,
      action: () => context.read<UserProvider>().sendFriendRequest(user.id),
      successMessage: 'Friend request sent to ${user.name}',
      errorMessage: 'Could not send friend request',
    );
  }

  /// Accepts an incoming request from [user].
  Future<void> _acceptFriendRequest(User user) async {
    await _runUserAction(
      user: user,
      action: () => context.read<UserProvider>().acceptFriendRequest(user.id),
      successMessage: '${user.name} is now your friend',
      errorMessage: 'Could not accept friend request',
    );
  }

  /// Declines an incoming request from [user].
  Future<void> _declineFriendRequest(User user) async {
    await _runUserAction(
      user: user,
      action: () => context.read<UserProvider>().declineFriendRequest(user.id),
      successMessage: 'Declined request from ${user.name}',
      errorMessage: 'Could not decline friend request',
    );
  }

  /// Removes [user] from accepted friends and reloads relationships.
  Future<void> _removeFriend(User user) async {
    // Removing a friend changes the same lists that drive this search screen,
    // so the screen reloads users after the provider confirms the backend call.
    await _runUserAction(
      user: user,
      action: () => context.read<UserProvider>().removeFriend(user.id),
      successMessage: '${user.name} removed from friends',
      errorMessage: 'Could not remove friend',
    );
  }

  /// Returns a success signal so the messages view refreshes its contacts.
  void _goBack() {
    Navigator.of(context).pop(true);
  }

  /// Chooses controls according to friendship or pending-request state.
  Widget _trailingForUser(User user) {
    final isFriend = _friendIds.contains(user.id);
    final hasIncomingRequest = _incomingRequestIds.contains(user.id);
    final hasOutgoingRequest = _outgoingRequestIds.contains(user.id);
    final isWorking = _workingUserIds.contains(user.id);

    // Pick one trailing control based on the relationship state with this user.
    if (isFriend) {
      // Existing friends get a direct remove action instead of only a status
      // icon, making the friendship reversible from the same search list.
      return OutlinedButton(
        onPressed: isWorking ? null : () => _removeFriend(user),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.redAccent,
          side: const BorderSide(color: Colors.redAccent),
        ),
        child: isWorking
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.redAccent,
                ),
              )
            : const Text('Remove'),
      );
    }

    if (hasIncomingRequest) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: isWorking ? null : () => _acceptFriendRequest(user),
            icon: const Icon(Icons.check, color: Colors.greenAccent),
            tooltip: 'Accept',
          ),
          IconButton(
            onPressed: isWorking ? null : () => _declineFriendRequest(user),
            icon: const Icon(Icons.close, color: Colors.redAccent),
            tooltip: 'Decline',
          ),
        ],
      );
    }

    if (hasOutgoingRequest) {
      return Text(
        'Pending',
        style: TextStyle(
          color: context.appMutedText,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return ElevatedButton(
      onPressed: isWorking ? null : () => _sendFriendRequest(user),
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        disabledBackgroundColor: context.appSurfaceAlt,
      ),
      child: isWorking
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Text('Add'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleUsers = _visibleUsers;
    // Search screen colors follow the global theme switch from Profile.
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return WillPopScope(
      onWillPop: () async {
        _goBack();
        return false;
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _goBack,
                      icon: Icon(
                        Icons.arrow_back,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Find users',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: colorScheme.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Search users',
                    hintStyle: TextStyle(color: context.appMutedText),
                    prefixIcon: Icon(Icons.search, color: context.appMutedText),
                    fillColor: context.appSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      )
                    : visibleUsers.isEmpty
                    ? Center(
                        child: Text(
                          'No users found',
                          style: TextStyle(color: context.appMutedText),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadUsers,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: visibleUsers.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final user = visibleUsers[index];

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: context.appSurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: context.appSubtleBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ProfileAvatar(
                                    user: user,
                                    radius: 24,
                                    backgroundColor:
                                        context.appAvatarBackground,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: colorScheme.onSurface,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          user.email,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: context.appMutedText,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  _trailingForUser(user),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
