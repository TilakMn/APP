import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class ChatService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // ─── Group CRUD ───────────────────────────────────────────────
  Future<String?> createGroup({
    required String name,
    required String description,
    required String adminUid,
    int? maxMembers,
    bool codeExpires = false,
  }) async {
    try {
      final code = _generateCode();
      final group = GroupModel(
        id: '',
        name: name,
        description: description,
        joinCode: code,
        adminUid: adminUid,
        memberUids: [adminUid],
        maxMembers: maxMembers,
        codeExpiresAt: codeExpires
            ? DateTime.now().add(const Duration(hours: 24))
            : null,
        createdAt: DateTime.now(),
        lastMessage: 'Group created',
        lastMessageAt: DateTime.now(),
      );
      final ref = await _db.collection('groups').add(group.toMap());
      // also store code lookup for fast validation
      await _db.collection('codes').doc(code).set({
        'groupId': ref.id,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'expiresAt': group.codeExpiresAt?.millisecondsSinceEpoch,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> joinGroupByCode(String code, String uid) async {
    try {
      final codeDoc = await _db.collection('codes').doc(code.toUpperCase()).get();
      if (!codeDoc.exists) return 'Invalid code. Please check and try again.';

      final data = codeDoc.data()!;
      final expiresAt = data['expiresAt'];
      if (expiresAt != null &&
          DateTime.now().isAfter(DateTime.fromMillisecondsSinceEpoch(expiresAt))) {
        return 'This code has expired. Ask the admin for a new one.';
      }

      final groupId = data['groupId'] as String;
      final groupDoc = await _db.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) return 'Group not found.';

      final group = GroupModel.fromMap(groupDoc.data()!, groupId);
      if (group.memberUids.contains(uid)) return 'You are already in this group.';
      if (group.isFull) return 'This group has reached its member limit.';

      await _db.collection('groups').doc(groupId).update({
        'memberUids': FieldValue.arrayUnion([uid]),
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> regenerateCode(String groupId, String oldCode) async {
    try {
      final newCode = _generateCode();
      await _db.collection('groups').doc(groupId).update({'joinCode': newCode});
      await _db.collection('codes').doc(oldCode).delete();
      await _db.collection('codes').doc(newCode).set({'groupId': groupId});
      return newCode;
    } catch (e) {
      return null;
    }
  }

  Future<void> removeMember(String groupId, String memberUid) async {
    await _db.collection('groups').doc(groupId).update({
      'memberUids': FieldValue.arrayRemove([memberUid]),
    });
  }

  // ─── Messages ─────────────────────────────────────────────────
  Stream<List<MessageModel>> groupMessages(String groupId) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => MessageModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> sendMessage({
    required String groupId,
    required String senderUid,
    required String senderName,
    required String content,
    MessageType type = MessageType.text,
    String? mediaUrl,
  }) async {
    final msg = MessageModel(
      id: '',
      groupId: groupId,
      senderUid: senderUid,
      senderName: senderName,
      content: content,
      type: type,
      status: MessageStatus.sent,
      sentAt: DateTime.now(),
      mediaUrl: mediaUrl,
    );
    final ref = await _db
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .add(msg.toMap());

    await _db.collection('groups').doc(groupId).update({
      'lastMessage': type == MessageType.text ? content : '📎 Media',
      'lastMessageAt': DateTime.now().millisecondsSinceEpoch,
    });

    // mark delivered
    await ref.update({'status': MessageStatus.delivered.index});
  }

  Future<void> markSeen(String groupId, String messageId, String uid) async {
    await _db
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .update({
      'seenBy': FieldValue.arrayUnion([uid]),
      'status': MessageStatus.seen.index,
    });
  }

  // ─── Direct Messages ──────────────────────────────────────────
  String _dmId(String a, String b) =>
      a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  Stream<List<DirectMessage>> directMessages(String myUid, String otherUid) {
    final id = _dmId(myUid, otherUid);
    return _db
        .collection('dms')
        .doc(id)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => DirectMessage.fromMap(d.data(), d.id)).toList());
  }

  Future<void> sendDM({
    required String fromUid,
    required String toUid,
    required String content,
  }) async {
    final id = _dmId(fromUid, toUid);
    final msg = DirectMessage(
      id: '',
      fromUid: fromUid,
      toUid: toUid,
      content: content,
      sentAt: DateTime.now(),
    );
    await _db.collection('dms').doc(id).collection('messages').add(msg.toMap());
  }

  // ─── User's groups ────────────────────────────────────────────
  Stream<List<GroupModel>> userGroups(String uid) {
    return _db
        .collection('groups')
        .where('memberUids', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => GroupModel.fromMap(d.data(), d.id)).toList());
  }

  // ─── Helpers ──────────────────────────────────────────────────
  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final buf = StringBuffer();
    for (int i = 0; i < 6; i++) {
      buf.write(chars[_uuid.v4().codeUnitAt(i) % chars.length]);
    }
    return buf.toString();
  }
}
