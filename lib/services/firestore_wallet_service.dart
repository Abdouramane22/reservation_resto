import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/firestore_paths.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/network_guard.dart';
import '../models/recharge_model.dart';
import '../models/results.dart';
import '../models/user_model.dart';
import 'business_rules.dart';
import 'wallet_service.dart';

class FirestoreWalletService implements WalletService {
  FirestoreWalletService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  Stream<List<UserModel>> etudiants({String recherche = ''}) {
    final q = recherche.trim().toLowerCase();
    return mapStreamErrors(
      _db
          .collection(FirestorePaths.users)
          .where('role', isEqualTo: UserRole.student.name)
          .limit(500)
          .snapshots()
          .map((snap) {
            final list =
                snap.docs
                    .map((d) => UserModel.fromMap(d.id, d.data()))
                    .where(
                      (u) =>
                          q.isEmpty ||
                          u.nom.toLowerCase().contains(q) ||
                          u.email.toLowerCase().contains(q),
                    )
                    .toList()
                  ..sort(
                    (a, b) =>
                        a.nom.toLowerCase().compareTo(b.nom.toLowerCase()),
                  );
            return list;
          }),
    );
  }

  @override
  Future<RechargeResult> recharger({
    required String studentId,
    required int montant,
  }) async {
    WalletRules.validateAmount(montant);
    final manager = _auth.currentUser;
    if (manager == null) throw AppException.unauthenticated();

    // Identifiant fixé avant la transaction : stable en cas de nouvelle tentative.
    final rechargeRef = _db.collection(FirestorePaths.recharges).doc();
    final studentRef = _db.collection(FirestorePaths.users).doc(studentId);

    return NetworkGuard.run(
      () => _db.runTransaction<RechargeResult>((tx) async {
        final snap = await tx.get(studentRef);
        final data = snap.data();
        if (!snap.exists || data == null) {
          throw AppException.notFound('Étudiant');
        }
        final student = UserModel.fromMap(snap.id, data);
        if (student.role != UserRole.student) {
          throw AppException.notFound('Étudiant');
        }

        final newSolde = student.solde + montant;
        // Le solde ne change jamais sans l'opération correspondante.
        tx.set(rechargeRef, {
          'studentId': student.uid,
          'studentNom': student.nom,
          'managerId': manager.uid,
          'montant': montant,
          'date': FieldValue.serverTimestamp(),
          'type': 'recharge',
        });
        tx.update(studentRef, {'solde': newSolde, 'lastOpId': rechargeRef.id});

        return RechargeResult(
          recharge: RechargeModel(
            id: rechargeRef.id,
            studentId: student.uid,
            studentNom: student.nom,
            managerId: manager.uid,
            montant: montant,
            date: DateTime.now(),
          ),
          nouveauSolde: newSolde,
        );
      }),
    );
  }

  @override
  Stream<List<RechargeModel>> recharges({String? studentId, int limite = 50}) {
    Query<Map<String, dynamic>> q = _db.collection(FirestorePaths.recharges);
    if (studentId != null) q = q.where('studentId', isEqualTo: studentId);
    q = q.orderBy('date', descending: true).limit(limite);
    return mapStreamErrors(
      q.snapshots().map(
        (snap) => snap.docs
            .map((d) => RechargeModel.fromMap(d.id, d.data()))
            .toList(),
      ),
    );
  }
}
