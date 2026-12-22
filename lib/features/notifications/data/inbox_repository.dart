import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// What happened, from the recipient's point of view.
enum InboxType {
  /// A student applied to one of the organiser's jobs.
  applicationSubmitted('application_submitted'),

  /// The organiser accepted the student's application.
  applicationAccepted('application_accepted'),

  /// The organiser rejected the student's application.
  applicationRejected('application_rejected');

  const InboxType(this.id);
  final String id;

  static InboxType? fromId(Object? id) {
    for (final type in values) {
      if (type.id == id) return type;
    }
    return null;
  }
}

/// One message in a user's inbox, stored at `inbox/{uid}/items/{id}`.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.type,
    required this.jobId,
    required this.applicationId,
    required this.jobTitle,
    required this.actorName,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final InboxType type;
  final String jobId;
  final String applicationId;
  final String jobTitle;
  final String actorName;
  final bool read;
  final DateTime? createdAt;

  static InboxItem? fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final type = InboxType.fromId(d?['type']);
    if (d == null || type == null) return null;
    return InboxItem(
      id: doc.id,
      type: type,
      jobId: d['jobId'] as String? ?? '',
      applicationId: d['applicationId'] as String? ?? '',
      jobTitle: d['jobTitle'] as String? ?? '',
      actorName: d['actorName'] as String? ?? '',
      read: d['read'] == true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Reads and writes inbox messages. Messages are written by the person who
/// caused them (the app has no server), and Firestore rules check that each
/// one matches a real application change.
class InboxRepository {
  const InboxRepository(this.db);

  final FirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> items(String uid) =>
      db.collection('inbox').doc(uid).collection('items');

  /// Newest first.
  Stream<List<InboxItem>> watch(String uid, {int limit = 60}) => items(uid)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (snap) => [for (final doc in snap.docs) ?InboxItem.fromSnapshot(doc)],
      );

  Stream<List<InboxItem>> watchUnread(String uid) => items(uid)
      .where('read', isEqualTo: false)
      .snapshots()
      .map(
        (snap) => [for (final doc in snap.docs) ?InboxItem.fromSnapshot(doc)],
      );

  Future<void> markRead(String uid, String itemId) =>
      items(uid).doc(itemId).update({'read': true});

  Future<void> markAllRead(String uid, Iterable<InboxItem> unread) async {
    final batch = db.batch();
    for (final item in unread) {
      batch.update(items(uid).doc(item.id), {'read': true});
    }
    await batch.commit();
  }

  Future<void> delete(String uid, String itemId) =>
      items(uid).doc(itemId).delete();

  /// Tells the organiser that [studentName] applied. Best effort: a failure
  /// here never undoes the application itself.
  Future<void> notifyApplicationSubmitted({
    required String organiserUid,
    required String applicationId,
    required String jobId,
    required String jobTitle,
    required String studentName,
    required String senderUid,
  }) => _send(
    recipientUid: organiserUid,
    itemId: '${applicationId}_submitted',
    data: {
      'type': InboxType.applicationSubmitted.id,
      'jobId': jobId,
      'applicationId': applicationId,
      'jobTitle': jobTitle,
      'actorName': studentName,
      'senderUid': senderUid,
    },
  );

  /// Tells the student the organiser's decision. Best effort, as above.
  Future<void> notifyApplicationDecision({
    required String studentUid,
    required String applicationId,
    required String jobId,
    required String jobTitle,
    required String organiserName,
    required bool accepted,
    required String senderUid,
  }) => _send(
    recipientUid: studentUid,
    itemId: '${applicationId}_decision',
    data: {
      'type': accepted
          ? InboxType.applicationAccepted.id
          : InboxType.applicationRejected.id,
      'jobId': jobId,
      'applicationId': applicationId,
      'jobTitle': jobTitle,
      'actorName': organiserName,
      'senderUid': senderUid,
    },
  );

  Future<void> _send({
    required String recipientUid,
    required String itemId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await items(recipientUid).doc(itemId).set({
        ...data,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Inbox message $itemId not sent: $error');
    }
  }
}
