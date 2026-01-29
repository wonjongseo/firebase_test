import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jg_chat/controllers/auth_controller.dart';
import 'package:jg_chat/models/friendship_model.dart';
import 'package:jg_chat/models/user_model.dart';
import 'package:jg_chat/routes/app_routes.dart';
import 'package:jg_chat/services/firestore_service.dart';

class FriendsController extends GetxController {
  final _firestoreService = FirestoreService();
  final _authController = Get.find<AuthController>();

  final _friendships = <FriendshipModel>[].obs;

  final _friends = <UserModel>[].obs;

  final _isLoading = false.obs;
  final _error = ''.obs;
  final _searchQuery = ''.obs;

  final _filteredFriends = <UserModel>[].obs;

  StreamSubscription? _friendshipSubscription;

  List<FriendshipModel> get friendships => _friendships.toList();
  List<UserModel> get friends => _friends;
  List<UserModel> get filteredFriends => _filteredFriends;

  bool get isLoading => _isLoading.value;
  String get error => _error.value;
  String get searchQuery => _searchQuery.value;

  @override
  void onInit() {
    super.onInit();
    _loadFriends();

    debounce(
      _searchQuery,
      (_) => _fliterFriends(),
      time: Duration(milliseconds: 300),
    );
  }

  @override
  void onClose() {
    _friendshipSubscription?.cancel();
    super.onClose();
  }

  void _loadFriends() async {
    final currentUserId = _authController.user?.uid;

    if (currentUserId != null) {
      _friendshipSubscription?.cancel();

      _friendshipSubscription = _firestoreService
          .getFriendsStream(currentUserId)
          .listen((friendshipList) {
            _friendships.value = friendshipList;
            _loadFriendDetail(currentUserId, friendshipList);
          });
    }
  }

  Future<void> _loadFriendDetail(
    String currentUserId,
    List<FriendshipModel> friendshipList,
  ) async {
    try {
      _isLoading.value = true;
      List<UserModel> friendUsers = [];
      final futures =
          friendshipList.map((friendship) async {
            String friendId = friendship.getOhterUserId(currentUserId);
            return await _firestoreService.getUser(friendId);
          }).toList();

      final result = await Future.wait(futures);

      for (var friend in result) {
        if (friend != null) {
          friendUsers.add(friend);
        }
      }
      _friends.value = friendUsers;
      _fliterFriends();
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoading.value = false;
    }
  }

  void _fliterFriends() async {
    final query = _searchQuery.value.toLowerCase();

    if (query.isEmpty) {
      _filteredFriends.value = _friends;
    } else {
      _filteredFriends.value =
          _friends
              .where(
                (friend) =>
                    friend.displayName.toLowerCase().contains(query) ||
                    friend.email.toLowerCase().contains(query),
              )
              .toList();
    }
  }

  void updateSearchQuery(String query) {
    _searchQuery.value = query;
  }

  void clearSearch() {
    _searchQuery.value = '';
  }

  Future<void> refreshFriends() async {
    final currentUserId = _authController.user?.uid;
    if (currentUserId != null) {
      _loadFriends();
    }
  }

  Future<void> removeFriend(UserModel friend) async {
    try {
      final result = await Get.dialog(
        AlertDialog(
          title: Text('친구 삭제'),
          content: Text('정말 친구 목록에서 삭제하시곘습니까?'),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: Text('아니요'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              onPressed: () => Get.back(result: true),
              child: Text('네'),
            ),
          ],
        ),
      );

      if (result == true) {
        final currentUserId = _authController.user?.uid;
        if (currentUserId != null) {
          _isLoading.value = true;
          await _firestoreService.removeFriendShip(currentUserId, friend.id);

          Get.snackbar('Success', '친구 목록에서 삭제되었습니다');
        }
      }
    } catch (e) {
      Get.snackbar('Error', '친구 삭제에 실패하였습니다.');
      print('Error on removeFriend ${e}');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> blockFriend(UserModel friend) async {
    try {
      final result = await Get.dialog(
        AlertDialog(
          title: Text('친구 차단'),
          content: Text('정말 친구를 차단하시곘습니까?'),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: Text('아니요'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              onPressed: () => Get.back(result: true),
              child: Text('네'),
            ),
          ],
        ),
      );

      if (result == true) {
        final currentUserId = _authController.user?.uid;
        if (currentUserId != null) {
          _isLoading.value = true;
          await _firestoreService.blockUser(currentUserId, friend.id);

          Get.snackbar('Success', '친구가 차단 되었습니다.');
        }
      }
    } catch (e) {
      Get.snackbar('Error', '친구 차단에 실패하였습니다.');
      print('Error on blockFriend ${e}');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> startChat(UserModel user) async {
    try {
      _isLoading.value = true;

      final currentUserId = _authController.user?.uid;
      if (currentUserId == null) return;

      Get.toNamed(
        AppRoutes.chat,
        arguments: {'chatId': null, 'otherUser': user.id, 'isNewChat': true},
      );
    } catch (e) {
      Get.snackbar('Error', '메세지 전송에 실패하였습니다.');
      print('Error on startChat ${e}');
    } finally {
      _isLoading.value = false;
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

  void openFriendRequests() {
    Get.toNamed(AppRoutes.friendRequests);
  }

  void clearError() {
    _error.value = '';
  }
}
