import 'dart:convert';

enum FriendRequestStatus { pending, accepted, declined }

class FriendRequestMobel {
  final String id;
  final String senderId;
  final String receiverId; //receiverId
  final FriendRequestStatus status;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final String? message;

  FriendRequestMobel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    this.status = FriendRequestStatus.pending,
    required this.createdAt,
    this.respondedAt,
    this.message,
  });

  Map<String, dynamic> toMap() {
    final result = <String, dynamic>{};

    result.addAll({'id': id});
    result.addAll({'senderId': senderId});
    result.addAll({'receiverId': receiverId});
    result.addAll({'status': status.name});
    result.addAll({'createdAt': createdAt.millisecondsSinceEpoch});
    if (respondedAt != null) {
      result.addAll({'respondedAt': respondedAt!.millisecondsSinceEpoch});
    }
    if (message != null) {
      result.addAll({'message': message});
    }

    return result;
  }

  factory FriendRequestMobel.fromMap(Map<String, dynamic> map) {
    return FriendRequestMobel(
      id: map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      status: FriendRequestStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => FriendRequestStatus.pending,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      respondedAt:
          map['respondedAt'] != null
              ? DateTime.fromMillisecondsSinceEpoch(map['respondedAt'])
              : null,
      message: map['message'],
    );
  }

  String toJson() => json.encode(toMap());

  factory FriendRequestMobel.fromJson(String source) =>
      FriendRequestMobel.fromMap(json.decode(source));

  FriendRequestMobel copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    FriendRequestStatus? status,
    DateTime? createdAt,
    DateTime? respondedAt,
    String? message,
  }) {
    return FriendRequestMobel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
      message: message ?? this.message,
    );
  }
}
