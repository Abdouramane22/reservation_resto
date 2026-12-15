import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/network_guard.dart';
import '../models/app_notification.dart';
import 'notification_service.dart';

class FirestoreNotificationService implements NotificationService {
  FirestoreNotificationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> _collection(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('notifications');

  @override
  Stream<List<AppNotification>> notifications({int limite = 50}) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream<List<AppNotification>>.error(
        AppException.unauthenticated(),
      );
    }
    return mapStreamErrors(
      _collection(uid)
          .orderBy('createdAt', descending: true)
          .limit(limite)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => AppNotification.fromMap(doc.id, doc.data()))
                .toList(),
          ),
    );
  }

  @override
  Future<void> marquerLue(String notificationId) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw AppException.unauthenticated();
    return NetworkGuard.run(
      () => _collection(uid).doc(notificationId).update({'lu': true}),
    );
  }

  @override
  Future<void> toutMarquerLu() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw AppException.unauthenticated();
    return NetworkGuard.run(() async {
      final snapshot = await _collection(uid)
          .where('lu', isEqualTo: false)
          .limit(450)
          .get();
      if (snapshot.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'lu': true});
      }
      await batch.commit();
    });
  }
}
