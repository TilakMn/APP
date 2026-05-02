// ─── User Model ───────────────────────────────────────────────
class UserModel {
  final String uid;
  final String username;
  final String phone;
  final String? email;
  final String? photoUrl;
  final DateTime createdAt;
  final bool isOnline;
  final DateTime? lastSeen;

  UserModel({
    required this.uid,
    required this.username,
    required this.phone,
    this.email,
    this.photoUrl,
    required this.createdAt,
    this.isOnline = false,
    this.lastSeen,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
        uid: map['uid'] ?? '',
        username: map['username'] ?? '',
        phone: map['phone'] ?? '',
        email: map['email'],
        photoUrl: map['photoUrl'],
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
        isOnline: map['isOnline'] ?? false,
        lastSeen: map['lastSeen'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['lastSeen'])
            : null,
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'username': username,
        'phone': phone,
        'email': email,
        'photoUrl': photoUrl,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'isOnline': isOnline,
        'lastSeen': lastSeen?.millisecondsSinceEpoch,
      };
}

// ─── Group Model ───────────────────────────────────────────────
class GroupModel {
  final String id;
  final String name;
  final String description;
  final String joinCode;
  final String adminUid;
  final List<String> memberUids;
  final int? maxMembers;
  final DateTime? codeExpiresAt;
  final DateTime createdAt;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? photoUrl;

  GroupModel({
    required this.id,
    required this.name,
    required this.description,
    required this.joinCode,
    required this.adminUid,
    required this.memberUids,
    this.maxMembers,
    this.codeExpiresAt,
    required this.createdAt,
    this.lastMessage,
    this.lastMessageAt,
    this.photoUrl,
  });

  bool get isCodeExpired =>
      codeExpiresAt != null && DateTime.now().isAfter(codeExpiresAt!);

  bool get isFull =>
      maxMembers != null && memberUids.length >= maxMembers!;

  factory GroupModel.fromMap(Map<String, dynamic> map, String docId) =>
      GroupModel(
        id: docId,
        name: map['name'] ?? '',
        description: map['description'] ?? '',
        joinCode: map['joinCode'] ?? '',
        adminUid: map['adminUid'] ?? '',
        memberUids: List<String>.from(map['memberUids'] ?? []),
        maxMembers: map['maxMembers'],
        codeExpiresAt: map['codeExpiresAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['codeExpiresAt'])
            : null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
        lastMessage: map['lastMessage'],
        lastMessageAt: map['lastMessageAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['lastMessageAt'])
            : null,
        photoUrl: map['photoUrl'],
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'joinCode': joinCode,
        'adminUid': adminUid,
        'memberUids': memberUids,
        'maxMembers': maxMembers,
        'codeExpiresAt': codeExpiresAt?.millisecondsSinceEpoch,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'lastMessage': lastMessage,
        'lastMessageAt': lastMessageAt?.millisecondsSinceEpoch,
        'photoUrl': photoUrl,
      };
}

// ─── Message Model ─────────────────────────────────────────────
enum MessageType { text, image, video, file }
enum MessageStatus { sending, sent, delivered, seen }

class MessageModel {
  final String id;
  final String groupId;
  final String senderUid;
  final String senderName;
  final String content;
  final MessageType type;
  final MessageStatus status;
  final DateTime sentAt;
  final String? mediaUrl;
  final List<String> seenBy;

  MessageModel({
    required this.id,
    required this.groupId,
    required this.senderUid,
    required this.senderName,
    required this.content,
    this.type = MessageType.text,
    this.status = MessageStatus.sent,
    required this.sentAt,
    this.mediaUrl,
    this.seenBy = const [],
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, String docId) =>
      MessageModel(
        id: docId,
        groupId: map['groupId'] ?? '',
        senderUid: map['senderUid'] ?? '',
        senderName: map['senderName'] ?? '',
        content: map['content'] ?? '',
        type: MessageType.values[map['type'] ?? 0],
        status: MessageStatus.values[map['status'] ?? 1],
        sentAt: DateTime.fromMillisecondsSinceEpoch(map['sentAt'] ?? 0),
        mediaUrl: map['mediaUrl'],
        seenBy: List<String>.from(map['seenBy'] ?? []),
      );

  Map<String, dynamic> toMap() => {
        'groupId': groupId,
        'senderUid': senderUid,
        'senderName': senderName,
        'content': content,
        'type': type.index,
        'status': status.index,
        'sentAt': sentAt.millisecondsSinceEpoch,
        'mediaUrl': mediaUrl,
        'seenBy': seenBy,
      };
}

// ─── Direct Message Model ──────────────────────────────────────
class DirectMessage {
  final String id;
  final String fromUid;
  final String toUid;
  final String content;
  final MessageStatus status;
  final DateTime sentAt;

  DirectMessage({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.content,
    this.status = MessageStatus.sent,
    required this.sentAt,
  });

  factory DirectMessage.fromMap(Map<String, dynamic> map, String docId) =>
      DirectMessage(
        id: docId,
        fromUid: map['fromUid'] ?? '',
        toUid: map['toUid'] ?? '',
        content: map['content'] ?? '',
        status: MessageStatus.values[map['status'] ?? 1],
        sentAt: DateTime.fromMillisecondsSinceEpoch(map['sentAt'] ?? 0),
      );

  Map<String, dynamic> toMap() => {
        'fromUid': fromUid,
        'toUid': toUid,
        'content': content,
        'status': status.index,
        'sentAt': sentAt.millisecondsSinceEpoch,
      };
}
