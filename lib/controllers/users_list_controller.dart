import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:jg_chat/controllers/auth_controller.dart';
import 'package:jg_chat/models/friend_request_mobel.dart';
import 'package:jg_chat/models/friendship_model.dart';
import 'package:jg_chat/models/user_model.dart';
import 'package:jg_chat/routes/app_routes.dart';
import 'package:jg_chat/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

enum UserRelationshipStatus {
  none,
  friendRequestSent,
  friendRequestReceived,
  friends,
  blocked,
}

class UsersListController extends GetxController {
  final _firestoreService = FirestoreService();
  final _authController = Get.find<AuthController>();
  final Uuid _uuid = Uuid();
  final _users = <UserModel>[].obs;
  final _filterdUsers = <UserModel>[].obs;
  final _isLoading = false.obs;
  final _searchQuery = ''.obs;
  final _error = ''.obs;

  final _userRelationships = <String, UserRelationshipStatus>{}.obs;
  final _sentRequests = <FriendRequestMobel>[].obs;
  final _receivedRequests = <FriendRequestMobel>[].obs;

  final _friendships = <FriendshipModel>[].obs;

  List<UserModel> get user => _users;
  List<UserModel> get filterdUsers => _filterdUsers;
  bool get isLoading => _isLoading.value;
  String get searchQuery => _searchQuery.value;
  String get error => _error.value;
  Map<String, UserRelationshipStatus> get userRelationships =>
      _userRelationships;

  // List<FriendRequestMobel> get sentRequests => _sentRequests;
  // List<FriendRequestMobel> get receivedRequests => _receivedRequests;
  // List<FriendshipModel> get friendships => _friendships;

  @override
  void onInit() {
    super.onInit();
    _loadUsers();
    _loadRelationships();

    debounce(
      _searchQuery,
      (_) => _filterUsers(),
      time: Duration(milliseconds: 300),
    );
  }

  void _loadUsers() async {
    _users.bindStream(_firestoreService.getAllUsersStream());

    ever(_users, (userList) {
      final currentUserId = _authController.user?.uid;
      final otherUsers =
          userList.where((user) => user.id != currentUserId).toList();

      if (_searchQuery.isEmpty) {
        _filterdUsers.assignAll(otherUsers);
      } else {
        _filterUsers();
      }
    });
  }

  void _loadRelationships() async {
    final currentUserId = _authController.user?.uid;

    if (currentUserId != null) {
      _sentRequests.bindStream(
        _firestoreService.getSentFriendFriendRequestsStream(currentUserId),
      );
      _receivedRequests.bindStream(
        _firestoreService.getFriendRequestsStream(currentUserId),
      );
      _friendships.bindStream(
        _firestoreService.getFriendsStream(currentUserId),
      );

      ever(_sentRequests, (_) => _updateAllRelationshipStatus());
      ever(_receivedRequests, (_) => _updateAllRelationshipStatus());
      ever(_friendships, (_) => _updateAllRelationshipStatus());
      ever(_users, (_) => _updateAllRelationshipStatus());
    }
  }

  void _updateAllRelationshipStatus() {
    final currentUserId = _authController.user?.uid;

    if (currentUserId == null) {
      return;
    }

    for (var user in _users) {
      if (user.id != currentUserId) {
        final status = _calculateUserRelationshipStatus(user.id);
        _userRelationships[user.id] = status;
        // _userRelationships[user.id] = _determineRelationshipsStatus(user.id);
      }
    }
  }

  UserRelationshipStatus _calculateUserRelationshipStatus(String userId) {
    final currentUserId = _authController.user?.uid;

    if (currentUserId == null) {
      return UserRelationshipStatus.none;
    }

    final friendship = _friendships.firstWhereOrNull(
      (f) =>
          ((f.user1Id == currentUserId && f.user2Id == userId) ||
              (f.user1Id == userId && f.user2Id == currentUserId)),
    );

    if (friendship != null) {
      if (friendship.isBlocked) {
        return UserRelationshipStatus.blocked;
      } else {
        return UserRelationshipStatus.friends;
      }
    }

    final sentRequest = _sentRequests.firstWhereOrNull(
      (f) =>
          ((f.receiverId == userId) && f.status == FriendRequestStatus.pending),
    );

    if (sentRequest != null) {
      return UserRelationshipStatus.friendRequestSent;
    }

    final receivedRequest = _receivedRequests.firstWhereOrNull(
      (f) =>
          ((f.senderId == userId) && f.status == FriendRequestStatus.pending),
    );
    if (receivedRequest != null) {
      return UserRelationshipStatus.friendRequestReceived;
    }
    return UserRelationshipStatus.none;
  }

  void _filterUsers() {
    final currentUserId = _authController.user?.uid;
    final query = _searchQuery.value.toLowerCase();

    if (query.isEmpty) {
      _filterdUsers.value =
          _users.where((user) => user.id != currentUserId).toList();
      return;
    }

    _filterdUsers.value =
        _users.where((user) {
          return user.id != currentUserId &&
              (user.displayName.toLowerCase().contains(query) ||
                  user.email.toLowerCase().contains(query));
        }).toList();
  }

  void updateSearchQuery(String query) {
    _searchQuery.value = query;
  }

  void clearSearch() {
    _searchQuery.value = '';
  }

  Future<void> sendFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;

      if (currentUserId != null) {
        final request = FriendRequestMobel(
          id: _uuid.v4(),
          senderId: currentUserId,
          receiverId: user.id,
          createdAt: DateTime.now(),
        );

        _userRelationships[user.id] = UserRelationshipStatus.friendRequestSent;

        await _firestoreService.sendFriendRequest(request);

        Get.snackbar('Success', 'Friend request Sent to ${user.displayName}');
      }
    } catch (e) {
      _userRelationships[user.id] = UserRelationshipStatus.none;
      _error.value = e.toString();
      print('Error on sendFriendRequest: $e');
      Get.snackbar('Error', 'Faild to request Sent to ${user.displayName}');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> cancelFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;

      if (currentUserId != null) {
        final request = _sentRequests.firstWhereOrNull(
          (request) =>
              request.receiverId == user.id &&
              request.status == FriendRequestStatus.pending,
        );

        if (request != null) {
          _userRelationships[user.id] = UserRelationshipStatus.none;
          await _firestoreService.cancelFriendRequest(request.id);
          Get.snackbar('Success', 'cancelFriendRequest ${user.displayName}');
        }
      }
    } catch (e) {
      _userRelationships[user.id] = UserRelationshipStatus.friendRequestSent;
      _error.value = e.toString();
      print('Error on cancelFriendRequest: $e');
      Get.snackbar('Error', 'Faild to cancelFriendRequest ${e.toString()}');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> acceptFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;

      if (currentUserId != null) {
        final reqeust = _receivedRequests.firstWhereOrNull(
          (r) =>
              r.senderId == user.id && r.status == FriendRequestStatus.pending,
        );

        if (reqeust != null) {
          _userRelationships[user.id] = UserRelationshipStatus.friends;
          _firestoreService.respondToFriendRequest(
            reqeust.id,
            FriendRequestStatus.accepted,
          );
          Get.snackbar('Success', 'acceptFriendRequest ${user.displayName}');
        }
      }
    } catch (e) {
      _userRelationships[user.id] =
          UserRelationshipStatus.friendRequestReceived;
      _error.value = e.toString();
      print('Error on acceptlFriendRequest: $e');
      Get.snackbar('Error', 'Faild to acceptlFriendRequest ${e.toString()}');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> declineFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;

      if (currentUserId != null) {
        final reqeust = _receivedRequests.firstWhereOrNull(
          (r) =>
              r.senderId == user.id && r.status == FriendRequestStatus.pending,
        );

        if (reqeust != null) {
          _userRelationships[user.id] = UserRelationshipStatus.none;
          _firestoreService.respondToFriendRequest(
            reqeust.id,
            FriendRequestStatus.declined,
          );
          Get.snackbar('Success', 'declineFriendRequest ${user.displayName}');
        }
      }
    } catch (e) {
      _userRelationships[user.id] =
          UserRelationshipStatus.friendRequestReceived;
      _error.value = e.toString();
      print('Error on declinelFriendRequest: $e');
      Get.snackbar('Error', 'Faild to declinelFriendRequest ${e.toString()}');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> startChat(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;

      if (currentUserId == null) return;

      final relationship =
          _userRelationships[user.id] ?? UserRelationshipStatus.none;

      if (relationship != UserRelationshipStatus.friends) {
        Get.snackbar('Info', '채팅할 수 없습니다. 친구요청을 먼저 해주세요');
        return;
      }

      final chatId = await _firestoreService.createOrGetChat(
        currentUserId,
        user.id,
      );
      if (chatId.isNotEmpty) {
        Get.snackbar('Success', '채팅을 시작해보세요!');
        Get.toNamed(
          AppRoutes.chat,
          arguments: {'chatId': chatId, 'otherUser': user},
        );
      }
    } catch (e) {
      _error.value = e.toString();
      print('Error on startChat: $e');
      Get.snackbar('Error', 'Faild to startChat ${e.toString()}');
    } finally {
      _isLoading.value = false;
    }
  }

  UserRelationshipStatus getUserRelationshipStatus(String userId) {
    return _userRelationships[userId] ?? UserRelationshipStatus.none;
  }

  String getUserRelationshipButtonText(UserRelationshipStatus status) {
    switch (status) {
      case UserRelationshipStatus.none:
        return '친구 추가';
      case UserRelationshipStatus.friendRequestSent:
        return '요청된 친구';
      case UserRelationshipStatus.friendRequestReceived:
        return '승인';
      case UserRelationshipStatus.friends:
        return '메세지';
      case UserRelationshipStatus.blocked:
        return '차단';
    }
  }

  IconData getUserRelationshipButtonIcon(UserRelationshipStatus status) {
    switch (status) {
      case UserRelationshipStatus.none:
        return Icons.person_add;
      case UserRelationshipStatus.friendRequestSent:
        return Icons.access_time;
      case UserRelationshipStatus.friendRequestReceived:
        return Icons.check;
      case UserRelationshipStatus.friends:
        return Icons.chat_bubble_outline;
      case UserRelationshipStatus.blocked:
        return Icons.block;
    }
  }

  Color getUserRelationshipButtonColor(UserRelationshipStatus status) {
    switch (status) {
      case UserRelationshipStatus.none:
        return Colors.blue;
      case UserRelationshipStatus.friendRequestSent:
        return Colors.orange;
      case UserRelationshipStatus.friendRequestReceived:
        return Colors.green;
      case UserRelationshipStatus.friends:
        return Colors.blue;
      case UserRelationshipStatus.blocked:
        return Colors.redAccent;
    }
  }

  void handleRelationshipAction(UserModel user) {
    final status = getUserRelationshipStatus(user.id);

    switch (status) {
      case UserRelationshipStatus.none:
        sendFriendRequest(user);
        break;
      case UserRelationshipStatus.friendRequestSent:
        cancelFriendRequest(user);
        break;
      case UserRelationshipStatus.friendRequestReceived:
        acceptFriendRequest(user);
        break;
      case UserRelationshipStatus.friends:
        startChat(user);
        break;
      case UserRelationshipStatus.blocked:
        Get.snackbar('Info', '이미 차단한 친구입니다.');
        break;
    }
  }

  String getLastSeenText(UserModel user) {
    if (user.isOnline) {
      return '온라인';
    } else {
      final now = DateTime.now();
      final diff = now.difference(user.lastSeen);

      if (diff.inMinutes < 1) {
        return '방금 봄';
      } else if (diff.inHours < 1) {
        return '${diff.inMinutes}분 전에 봄';
      } else if (diff.inDays < 1) {
        return '${diff.inHours}시간 전에 봄';
      } else if (diff.inDays < 7) {
        return '${diff.inDays}일 전에 봄';
      } else {
        return '${user.lastSeen.year}/${user.lastSeen.month}/${user.lastSeen.day}';
      }
    }
  }

  void _clearError() {
    _error.value = '';
  }
}
