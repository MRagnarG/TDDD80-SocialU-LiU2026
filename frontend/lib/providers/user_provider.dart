// Coordinates current user, friends, friend requests, and profile image state.
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:socialu/models/user.dart';
import 'package:socialu/repositories/user_repository.dart';

/// Owns profile, friendship, and reusable user-cache state for the UI.
class UserProvider extends ChangeNotifier {
  bool _isLoading = false;
  User? _currentUser;
  String? _errorMessage;
  int _profileImageVersion = 0;

  final Map<int, User> _usersById = {};
  List<User> _allUsers = [];
  List<User> _friends = [];
  List<User> _incomingFriendRequests = [];
  List<User> _outgoingFriendRequests = [];

  /// Cache-busting version appended to the currently displayed profile image.
  int get profileImageVersion => _profileImageVersion;

  /// Whether profile retrieval or an avatar upload is in progress.
  bool get isLoading => _isLoading;

  /// Authenticated user's most recently loaded profile.
  User? get currentUser => _currentUser;

  /// Most recent profile or relationship operation failure.
  String? get errorMessage => _errorMessage;

  /// Accounts available for user search.
  List<User> get allUsers => List.unmodifiable(_allUsers);

  /// Accepted friends available for messaging.
  List<User> get friends => List.unmodifiable(_friends);

  /// Friendship requests that the current user can accept or decline.
  List<User> get incomingFriendRequests =>
      List.unmodifiable(_incomingFriendRequests);

  /// Requests sent by the current user that await a response.
  List<User> get outgoingFriendRequests =>
      List.unmodifiable(_outgoingFriendRequests);

  /// Finds a user already available locally without triggering network work.
  User? cachedUserById(int userId) {
    if (_currentUser?.id == userId) {
      return _currentUser;
    }

    return _usersById[userId];
  }

  /// Fetches and caches the profile of the currently authenticated user.
  Future<void> fetchCurrentUser() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Fetch the profile once and put it in the shared user cache.
      _currentUser = await UserRepository.fetchCurrentUser();

      if (_currentUser != null) {
        _usersById[_currentUser!.id] = _currentUser!;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes the profile and invalidates cached current-user avatar images.
  Future<void> refreshCurrentUser() async {
    await fetchCurrentUser();
    _profileImageVersion++;
    notifyListeners();
  }

  /// Uploads a new avatar and publishes the returned current-user profile.
  Future<void> uploadProfilePicture(XFile image) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Backend returns the updated user, including the new profile image url.
      _currentUser = await UserRepository.uploadProfilePicture(image);

      if (_currentUser != null) {
        _usersById[_currentUser!.id] = _currentUser!;
      }

      _profileImageVersion++;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Resolves [userId] from cache or the backend for avatars and author labels.
  Future<User?> getUserById(int userId, {bool forceRefresh = false}) async {
    if (!forceRefresh) {
      // Prefer cached users for event comments, participants, and message lists.
      final cachedUser = cachedUserById(userId);

      if (cachedUser != null) {
        return cachedUser;
      }
    }

    try {
      final user = await UserRepository.fetchUserById(userId);
      _usersById[user.id] = user;

      if (_currentUser?.id == user.id) {
        _currentUser = user;
      }

      notifyListeners();
      return user;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Retained convenience entry point for views needing the current profile.
  Future<void> getCurrentUserId() async {
    await fetchCurrentUser();
  }

  /// Shares fetched user records across participant, comment, and message UI.
  void _cacheUsers(List<User> users) {
    for (final user in users) {
      _usersById[user.id] = user;
    }
  }

  /// Fetches searchable users and stores them in the common user cache.
  Future<List<User>> fetchUsers() async {
    try {
      final users = await UserRepository.fetchUsers();
      _allUsers = users;
      _cacheUsers(users);
      _errorMessage = null;
      notifyListeners();
      return users;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return [];
    }
  }

  /// Fetches accepted friends that can appear in message conversations.
  Future<List<User>> fetchCurrentUserFriends() async {
    try {
      final friends = await UserRepository.fetchCurrentUserFriends();
      _friends = friends;
      _cacheUsers(friends);
      _errorMessage = null;
      notifyListeners();
      return friends;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return [];
    }
  }

  /// Fetches incoming and outgoing pending friendship requests.
  Future<void> fetchFriendRequests() async {
    try {
      final result = await UserRepository.fetchFriendRequests();

      // Split incoming and outgoing lists so views can choose the right action.
      _incomingFriendRequests = result['incoming'] ?? [];
      _outgoingFriendRequests = result['outgoing'] ?? [];

      _cacheUsers(_incomingFriendRequests);
      _cacheUsers(_outgoingFriendRequests);

      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Sends a new friendship request and refreshes pending request state.
  Future<bool> sendFriendRequest(int userId) async {
    try {
      await UserRepository.sendFriendRequest(userId);
      await fetchFriendRequests();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Accepts a request and reloads friends plus pending requests.
  Future<bool> acceptFriendRequest(int senderId) async {
    try {
      await UserRepository.acceptFriendRequest(senderId);
      await fetchCurrentUserFriends();
      await fetchFriendRequests();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Declines an incoming request and reloads pending request state.
  Future<bool> declineFriendRequest(int senderId) async {
    try {
      await UserRepository.declineFriendRequest(senderId);
      await fetchFriendRequests();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Removes an established friend relation and updates local friend state.
  Future<bool> removeFriend(int userId) async {
    try {
      await UserRepository.removeFriend(userId);
      // Remove the friend locally right away so screens using this provider
      // reflect the backend change without waiting for another full reload.
      _friends.removeWhere((friend) => friend.id == userId);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
