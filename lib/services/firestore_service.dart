import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:jg_chat/models/chat_model.dart';
import 'package:jg_chat/models/friend_request_mobel.dart';
import 'package:jg_chat/models/friendship_model.dart';
import 'package:jg_chat/models/message_model.dart';
import 'package:jg_chat/models/notification_model.dart';
import 'package:jg_chat/models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).set(user.toMap());
    } catch (e) {
      throw Exception('Failed to create user in: $e');
    }
  }

  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return UserModel.formMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user in: $e');
    }
  }

  Future<void> updateUserOnlineStatus(String userId, bool isOnline) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        await _firestore.collection('users').doc(userId).update({
          'isOnline': isOnline,
          'lastSeen': DateTime.now(),
        });
      }
    } catch (e) {
      throw Exception('Failed to updateUserOnlineStatus in: $e');
    }
  }

  Future<void> deleteUser(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).delete();
    } catch (e) {
      throw Exception('Failed to deleteUser in: $e');
    }
  }

  Stream<UserModel?> getUserStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.formMap(doc.data()!) : null);
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).update(user.toMap());
    } catch (e) {
      throw Exception('Failed to Update user in: $e');
    }
  }

  Stream<List<UserModel>> getAllUsersStream() {
    return _firestore
        .collection('users')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => UserModel.formMap(doc.data()))
                  .toList(),
        );
  }

  Future<void> sendFriendRequest(FriendRequestMobel request) async {
    try {
      await _firestore
          .collection('friendRequests')
          .doc(request.id)
          .set(request.toMap());

      final notificatonId =
          'friend_request_${request.senderId}_${request.receiverId}_${DateTime.now().millisecondsSinceEpoch}';

      await createNotification(
        NotificationModel(
          id: notificatonId,
          userId: request.receiverId,
          title: 'New Friend Request',
          body: 'You have recevied a new friend request',
          type: NotificationType.friendRequest,
          data: {'senderId': request.senderId, 'requestId': request.id},
          createdAt: DateTime.now(),
        ),
      );
    } catch (e) {
      throw Exception('Failed to sendFriendRequest: ${e.toString()}');
    }
  }

  Future<void> cancelFriendRequest(String requestId) async {
    try {
      final requestDoc =
          await _firestore.collection('friendRequests').doc(requestId).get();

      if (requestDoc.exists) {
        final request = FriendRequestMobel.fromMap(
          requestDoc.data() as Map<String, dynamic>,
        );

        await _firestore.collection('friendRequests').doc(requestId).delete();

        await deleteNotificationsByTypeAndUser(
          request.receiverId,
          NotificationType.friendRequest,
          request.senderId,
        );
      }
    } catch (e) {
      throw Exception('Failed to Cancel Friend Request: ${e.toString()}');
    }
  }

  Future<void> respondToFriendRequest(
    String requestId,
    FriendRequestStatus status,
  ) async {
    try {
      await _firestore.collection('friendRequests').doc(requestId).update({
        'status': status.name,
        'respondedAt': DateTime.now().millisecondsSinceEpoch,
      });

      final requestDoc =
          await _firestore.collection('friendRequests').doc(requestId).get();

      if (requestDoc.exists) {
        final request = FriendRequestMobel.fromMap(
          requestDoc.data() as Map<String, dynamic>,
        );

        if (status == FriendRequestStatus.accepted) {
          await createFriendShip(request.senderId, request.receiverId);

          await createNotification(
            NotificationModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              userId: request.senderId,
              title: 'Friend Request Accepted',
              body: 'Your Friend request has been accepted',
              type: NotificationType.friendRequestAccpeted,
              data: {'userId': request.receiverId},
              createdAt: DateTime.now(),
            ),
          );

          await _removeNotificationForCancelledRequest(
            request.receiverId,
            request.senderId,
          );
        } else if (status == FriendRequestStatus.declined) {
          await createNotification(
            NotificationModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              userId: request.senderId,
              title: 'Friend Request Declined',
              body: 'Your Friend request has been declined',
              type: NotificationType.friendRequestDeclined,
              data: {'userId': request.receiverId},
              createdAt: DateTime.now(),
            ),
          );
          await _removeNotificationForCancelledRequest(
            request.receiverId,
            request.senderId,
          );
        }
      }
    } catch (e) {
      throw Exception('Failed to respondToFriendRequest: ${e.toString()}');
    }
  }

  Stream<List<FriendRequestMobel>> getFriendRequestsStream(String userId) {
    return _firestore
        .collection('friendRequests')
        .where('receiverId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => FriendRequestMobel.fromMap(doc.data()))
                  .toList(),
        );
  }

  Stream<List<FriendRequestMobel>> getSentFriendFriendRequestsStream(
    String userId,
  ) {
    return _firestore
        .collection('friendRequests')
        .where('senderId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => FriendRequestMobel.fromMap(doc.data()))
                  .toList(),
        );
  }

  Future<FriendRequestMobel?> getFriendRequest(
    String senderId,
    String receiverId,
  ) async {
    try {
      final query =
          await _firestore
              .collection('friendRequests')
              .where('senderId', isEqualTo: senderId)
              .where('receiverId', isEqualTo: receiverId)
              .where('status', isEqualTo: 'pending')
              .get();

      if (query.docs.isNotEmpty) {
        return FriendRequestMobel.fromMap(query.docs.first.data());
      }

      return null;
    } catch (e) {
      throw Exception('Failed to getFriendRequest: ${e.toString()}');
    }
  }

  Future<void> createFriendShip(String user1Id, String user2Id) async {
    try {
      List<String> userIds = [user1Id, user2Id];
      userIds.sort();

      String freindShipId = '${userIds[0]}_${userIds[1]}';
      final freindShip = FriendshipModel(
        id: freindShipId,
        user1Id: userIds[0],
        user2Id: userIds[1],
        createdAt: DateTime.now(),
      );
      await _firestore
          .collection('friendships')
          .doc(freindShipId)
          .set(freindShip.toMap());
    } catch (e) {
      throw Exception('Failed to createFriendShip: ${e.toString()}');
    }
  }

  Future<void> removeFriendShip(String user1Id, String user2Id) async {
    try {
      List<String> userIds = [user1Id, user2Id];
      userIds.sort();

      String freindShipId = '${userIds[0]}_${userIds[1]}';

      await _firestore.collection('friendships').doc(freindShipId).delete();

      await createNotification(
        NotificationModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          userId: user2Id,
          title: 'FriendShip is Removed',
          body: 'Your Friend request has been Removed',
          type: NotificationType.friendRemoved,
          data: {'userId': user1Id},
          createdAt: DateTime.now(),
        ),
      );
    } catch (e) {
      throw Exception('Failed to removeFriendShip: ${e.toString()}');
    }
  }

  Future<void> blockUser(String blockerId, String blockedId) async {
    try {
      List<String> userIds = [blockerId, blockedId];
      userIds.sort();

      String freindShipId = '${userIds[0]}_${userIds[1]}';

      final doc =
          await _firestore.collection('friendships').doc(freindShipId).get();
      if (doc.exists) {
        await _firestore.collection('friendships').doc(freindShipId).update({
          'isBlocked': true,
          'blockedBy': blockerId,
        });
      }
    } catch (e) {
      throw Exception('Failed to blockUser: ${e.toString()}');
    }
  }

  Future<void> unBlockUser(String user1Id, String user2Id) async {
    try {
      List<String> userIds = [user1Id, user2Id];
      userIds.sort();

      String freindShipId = '${userIds[0]}_${userIds[1]}';

      final doc =
          await _firestore.collection('friendships').doc(freindShipId).get();
      if (doc.exists) {
        await _firestore.collection('friendships').doc(freindShipId).update({
          'isBlocked': false,
          'blockedBy': null,
        });
      }
    } catch (e) {
      throw Exception('Failed to unBlockUser: ${e.toString()}');
    }
  }

  Stream<List<FriendshipModel>> getFriendsStream(String userId) {
    return _firestore
        .collection('friendships')
        .where('user1Id', isEqualTo: userId)
        .snapshots()
        .asyncMap((snapshot1) async {
          final snapshot2 =
              await _firestore
                  .collection('friendships')
                  .where('user2Id', isEqualTo: userId)
                  .get();

          List<FriendshipModel> friendships = [];

          for (var doc in snapshot1.docs) {
            friendships.add(FriendshipModel.fromMap(doc.data()));
          }
          for (var doc in snapshot2.docs) {
            friendships.add(FriendshipModel.fromMap(doc.data()));
          }
          return friendships.where((f) => !f.isBlocked).toList();
        });
  }

  // Stream<List<FriendshipModel>> getFriendshipStream(String userId) {
  //   return _firestore
  //       .collection('friendships')
  //       .where('user1Id', isEqualTo: userId)
  //       .snapshots()
  //       .asyncMap((snapshot1) async {
  //         final snapshot2 =
  //             await _firestore
  //                 .collection('friendships')
  //                 .where('user2Id', isEqualTo: userId)
  //                 .get();

  //         List<FriendshipModel> friendships = [];

  //         for (var doc in snapshot1.docs) {
  //           friendships.add(FriendshipModel.fromMap(doc.data()));
  //         }
  //         for (var doc in snapshot2.docs) {
  //           friendships.add(FriendshipModel.fromMap(doc.data()));
  //         }

  //         return friendships.where((f) => !f.isBlocked).toList();
  //       });
  // }

  Future<FriendshipModel?> getFriendships(
    String user1Id,
    String user2Id,
  ) async {
    try {
      List<String> userIds = [user1Id, user2Id];
      userIds.sort();

      String freindShipId = '${userIds[0]}_${userIds[1]}';

      final doc =
          await _firestore.collection('friendships').doc(freindShipId).get();
      if (doc.exists) {
        return FriendshipModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to getFriendship  : ${e.toString()}');
    }
  }

  Future<bool> isUserBlocked(String userId, String otherUserId) async {
    try {
      List<String> userIds = [userId, otherUserId];
      userIds.sort();
      String freindShipId = '${userIds[0]}_${userIds[1]}';

      final doc =
          await _firestore.collection('friendships').doc(freindShipId).get();
      if (doc.exists) {
        final fs = FriendshipModel.fromMap(doc.data() as Map<String, dynamic>);

        return fs.isBlocked;
      }
      return false;
    } catch (e) {
      throw Exception('Failed to isUserBlocked  : ${e.toString()}');
    }
  }

  Future<bool> isUnFriended(String userId, String otherUserId) async {
    try {
      List<String> userIds = [userId, otherUserId];
      userIds.sort();

      String freindShipId = '${userIds[0]}_${userIds[1]}';

      final doc =
          await _firestore.collection('friendships').doc(freindShipId).get();

      return !doc.exists || (doc.exists && doc.data() == null);
    } catch (e) {
      throw Exception('Failed to isUnFriended  : ${e.toString()}');
    }
  }

  Future<String> createOrGetChat(String userId1, String userId2) async {
    try {
      final List<String> participants = [userId1, userId2];
      participants.sort();

      String chatId = '${participants[0]}_${participants[1]}';
      final chatRef = _firestore.collection('chats').doc(chatId);
      final chatDoc = await chatRef.get();
      if (!chatDoc.exists) {
        final newChat = ChatModel(
          id: chatId,
          participants: participants,
          unreadCount: {userId1: 0, userId2: 0},
          deletedBy: {userId1: false, userId2: false},
          deletedAt: {userId1: null, userId2: null},
          lastSeenBy: {userId1: DateTime.now(), userId2: DateTime.now()},
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await chatRef.set(newChat.toMap());
      } else {
        final existingChat = ChatModel.fromMap(
          chatDoc.data() as Map<String, dynamic>,
        );

        if (existingChat.isDeleteBy(userId1)) {
          await restoreChatForUser(chatId, userId1);
        }
        if (existingChat.isDeleteBy(userId2)) {
          await restoreChatForUser(chatId, userId2);
        }
      }
      return chatId;
    } catch (e) {
      throw Exception('Failed to createOrGetChat  : ${e.toString()}');
    }
  }

  Stream<List<ChatModel>> getUserChatsStream(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ChatModel.fromMap(doc.data()))
                  .where((chat) => !chat.isDeleteBy(userId))
                  .toList(),
        );
  }

  Future<void> updateChatLastMessage(
    String chatId,
    MessageModel message,
  ) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': message.content,
        'lastMessageTime': message.timeStamp.millisecondsSinceEpoch,
        'lastMessageSenderId': message.senderId,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
        // 'lastSeenBy': message.senderId,
        // 'unreadCount': {'userId1': 0, 'userId2': 1},
      });
    } catch (e) {
      throw Exception('Failed to updateChatLastMessage  : ${e.toString()}');
    }
  }

  Future<void> updateUserLastSeen(String chatId, String userId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'lastSeenBy.$userId': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      throw Exception('Failed to updateUserLastSeen  : ${e.toString()}');
    }
  }

  Future<void> deleteChatForUser(String chatId, String userId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'deletedBy.$userId': true,
        'deletedAt.$userId': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      throw Exception('Failed to deleteChatForUser  : ${e.toString()}');
    }
  }

  Future<void> restoreChatForUser(String chatId, String userId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'deletedBy.$userId': false,
      });
    } catch (e) {
      throw Exception('Failed to restoreChatForUser  : ${e.toString()}');
    }
  }

  Future<void> updateUnreadCount(
    String chatId,
    String userId,
    int count,
  ) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCount.$userId': count,
      });
    } catch (e) {
      throw Exception('Failed to updateUnreadCount  : ${e.toString()}');
    }
  }

  Future<void> restoreUnreadCount(String chatId, String userId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCount.$userId': 0,
      });
    } catch (e) {
      throw Exception('Failed to updateUnreadCount  : ${e.toString()}');
    }
  }

  Future<void> sendMessage(MessageModel mesasge) async {
    try {
      await _firestore
          .collection('messages')
          .doc(mesasge.id)
          .set(mesasge.toMap());

      String chatId = await createOrGetChat(
        mesasge.senderId,
        mesasge.receiverId,
      );

      await updateChatLastMessage(chatId, mesasge);
      await updateUserLastSeen(chatId, mesasge.senderId);
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      if (chatDoc.exists) {
        final chat = ChatModel.fromMap(chatDoc.data()!);
        int currentUnread = chat.getUnreadCount(mesasge.receiverId);

        await updateUnreadCount(chatId, mesasge.receiverId, currentUnread + 1);
      }
    } catch (e) {
      throw Exception('Failed to sendMessage  : ${e.toString()}');
    }
  }

  Stream<List<MessageModel>> getMessagesStream(String userId1, String userId2) {
    return _firestore
        .collection('messages')
        .where('senderId', whereIn: [userId1, userId2])
        .snapshots()
        .asyncMap((snapshot) async {
          List<String> participants = [userId1, userId2];
          participants.sort();
          String chatId = '${participants[0]}_${participants[1]}';

          final chatDoc =
              await _firestore.collection('chats').doc(chatId).get();

          ChatModel? chat;

          if (chatDoc.exists) {
            chat = ChatModel.fromMap(chatDoc.data()!);
          }

          List<MessageModel> messages = [];

          for (var doc in snapshot.docs) {
            final message = MessageModel.fromMap(doc.data()!);

            if ((message.senderId == userId1 &&
                    message.receiverId == userId2) ||
                (message.senderId == userId2 &&
                    message.receiverId == userId1)) {
              bool includeMessage = true;

              if (chat != null) {
                DateTime? currnetUserDeletetAt = chat.getDeletedAt(userId1);
                if (currnetUserDeletetAt != null &&
                    message.timeStamp.isBefore(currnetUserDeletetAt)) {
                  includeMessage = false;
                }
              }
              if (includeMessage) {
                messages.add(message);
              }
            }
          }
          messages.sort((a, b) => a.timeStamp.compareTo(b.timeStamp));
          return messages;
        });
  }

  Future<void> markMessageAsRead(String messageId) async {
    try {
      await _firestore.collection('messages').doc(messageId).update({
        'isRead': true,
      });
    } catch (e) {
      throw Exception('Failed to markMessageAsRead  : ${e.toString()}');
    }
  }

  Future<void> deleteMessageAsRead(String messageId) async {
    try {
      await _firestore.collection('messages').doc(messageId).delete();
    } catch (e) {
      throw Exception('Failed to deleteMessageAsRead  : ${e.toString()}');
    }
  }

  Future<void> editMessage(String messageId, String newContent) async {
    try {
      await _firestore.collection('messages').doc(messageId).update({
        'content': newContent,
        'isEdited': true,
        'editedAt': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      throw Exception('Failed to editMessage  : ${e.toString()}');
    }
  }

  Future<void> createNotification(NotificationModel notification) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toMap());
    } catch (e) {
      throw Exception('Failed to createNotification : ${e.toString()}');
    }
  }

  Stream<List<NotificationModel>> getNotificationsStream(String userId) {
    try {
      return _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) =>
                snapshot.docs
                    .map((doc) => NotificationModel.fromMap(doc.data()!))
                    .toList(),
          );
    } catch (e) {
      throw Exception('Failed to getNotificationsStream : ${e.toString()}');
    }
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      throw Exception('Failed to markNotificationAsRead : ${e.toString()}');
    }
  }

  Future<void> markAllNotificationAsRead(String userId) async {
    try {
      final snapshot =
          await _firestore
              .collection('notifications')
              .where('userId', isEqualTo: userId)
              .where('isRead', isEqualTo: false)
              .get();

      final batch = _firestore.batch();

      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to markNotificationAsRead : ${e.toString()}');
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      throw Exception('Failed to deleteNotification : ${e.toString()}');
    }
  }

  Future<void> deleteNotificationsByTypeAndUser(
    String userId,
    NotificationType type,
    String relatedUserId,
  ) async {
    try {
      final snapshot =
          await _firestore
              .collection('notifications')
              .where('userId', isEqualTo: userId)
              .where('type', isEqualTo: type.name)
              .get();

      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data();
        if (data['data'] != null &&
            (data['data']['senderId'] == relatedUserId ||
                data['data']['userId'] == relatedUserId)) {
          batch.delete(doc.reference);
        }
      }

      await batch.commit();
    } catch (e) {
      throw Exception(
        'Failed to deleteNotificationsByTypeAndUser : ${e.toString()}',
      );
    }
  }

  Future<void> _removeNotificationForCancelledRequest(
    String receiverId,
    String senderId,
  ) async {
    try {
      await deleteNotificationsByTypeAndUser(
        receiverId,
        NotificationType.friendRequest,
        senderId,
      );
    } catch (e) {
      throw Exception(
        'Failed to _removeNotificationForCancelledRequest : ${e.toString()}',
      );
    }
  }
}
