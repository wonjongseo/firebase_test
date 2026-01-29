import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jg_chat/controllers/auth_controller.dart';
import 'package:jg_chat/models/friend_request_mobel.dart';
import 'package:jg_chat/models/user_model.dart';
import 'package:jg_chat/services/firestore_service.dart';

class FreindRequestsController extends GetxController {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthController _authController = Get.find<AuthController>();
  final _receivedRequest = <FriendRequestMobel>[].obs;
  final _sendRequest = <FriendRequestMobel>[].obs;
  final _users = <String, UserModel>{}.obs;

  final _isLoading = false.obs;
  final _error = ''.obs;
  final _selectedTabIndex = 0.obs;

  List<FriendRequestMobel> get receivedRequest => _receivedRequest;
  List<FriendRequestMobel> get sendRequests => _sendRequest;

  bool get isLoading => _isLoading.value;
  String get error => _error.value;
  int get selectedTabIndex => _selectedTabIndex.value;

  @override
  void onInit() {
    super.onInit();
    _loadFriendRequests();
    _loadUsers();
  }

  void _loadFriendRequests() {
    final curUserId = _authController.user?.uid;
    if (curUserId != null) {
      _receivedRequest.bindStream(
        _firestoreService.getFriendRequestsStream(curUserId),
      );

      _sendRequest.bindStream(
        _firestoreService.getSentFriendFriendRequestsStream(curUserId),
      );
    }
  }

  void _loadUsers() {
    _users.bindStream(
      _firestoreService.getAllUsersStream().map((userList) {
        Map<String, UserModel> userMap = {};
        for (var user in userList) {
          userMap[user.id] = user;
        }
        return userMap;
      }),
    );
  }

  void changeTap(int index) {
    _selectedTabIndex.value = index;
  }

  UserModel? getUser(String userId) {
    return _users[userId];
  }

  Future<void> acceptRequest(FriendRequestMobel request) async {
    try {
      _isLoading.value = true;
      await _firestoreService.respondToFriendRequest(
        request.id,
        FriendRequestStatus.accepted,
      );
      Get.snackbar('Success', '친구 요청이 승인되었습니다');
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> declineRequest(FriendRequestMobel request) async {
    try {
      _isLoading.value = true;
      await _firestoreService.respondToFriendRequest(
        request.id,
        FriendRequestStatus.declined,
      );
      Get.snackbar('Success', '친구 요청이 거부되었습니다');
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> unblockUser(String userId) async {
    try {
      _isLoading.value = true;
      await _firestoreService.unBlockUser(_authController.user!.uid, userId);
      Get.snackbar('Success', '친구 차단이 해제되었습니다.');
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoading.value = false;
    }
  }

  String getRequestTimeText(UserModel user) {
    final now = DateTime.now();
    final diff = now.difference(user.lastSeen);

    if (diff.inMinutes < 1) {
      return '방금 봄';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}분 전';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}시간 전';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}일 전';
    } else {
      return '${user.lastSeen.year}/${user.lastSeen.month}/${user.lastSeen.day}';
    }
  }

  String getStatusText(FriendRequestStatus status) {
    switch (status) {
      case FriendRequestStatus.pending:
        return '대기';
      case FriendRequestStatus.accepted:
        return '승인';
      case FriendRequestStatus.declined:
        return '거절';
    }
  }

  Color getStatusColor(FriendRequestStatus status) {
    switch (status) {
      case FriendRequestStatus.pending:
        return Colors.orange;
      case FriendRequestStatus.accepted:
        return Colors.green;
      case FriendRequestStatus.declined:
        return Colors.red;
    }
  }

  void clearError() {
    _error.value = '';
  }
}
