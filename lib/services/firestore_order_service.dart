import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/firestore_paths.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/ids.dart';
import '../core/utils/network_guard.dart';
import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../models/results.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import 'business_rules.dart';
import 'order_service.dart';

/// Commande transactionnelle.
///
/// Une seule transaction Firestore : lecture (profil, menu, commande), contrôles
/// métier, puis écriture atomique du débit, du stock, de la commande et du ticket.
/// L'identifiant de commande `uid_menuId` est déterministe : une double
/// soumission ou une nouvelle tentative ne peut jamais produire un second débit.
/// Les règles Firestore (firestore.rules) re-vérifient la forme de chaque écriture.
class FirestoreOrderService implements OrderService {
  FirestoreOrderService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw AppException.unauthenticated();
    return uid;
  }

  @override
  Future<OrderReceipt> commander(String menuId) async {
    final uid = _requireUid();
    final orderId = OrderRules.orderId(uid, menuId);
    final qrToken = generateUuidV4(); // identifiant non devinable du ticket
    final reference = generateReference();

    final userRef = _db.collection(FirestorePaths.users).doc(uid);
    final menuRef = _db.collection(FirestorePaths.menus).doc(menuId);
    final orderRef = _db.collection(FirestorePaths.commandes).doc(orderId);
    final ticketRef = _db.collection(FirestorePaths.tickets).doc(qrToken);

    return NetworkGuard.run(
      () => _db.runTransaction<OrderReceipt>((tx) async {
        // 1. Toutes les lectures d'abord (contrainte des transactions Firestore).
        final userSnap = await tx.get(userRef);
        final menuSnap = await tx.get(menuRef);
        final orderSnap = await tx.get(orderRef);

        final userData = userSnap.data();
        if (!userSnap.exists || userData == null) {
          throw AppException.unauthenticated();
        }
        final profile = UserModel.fromMap(uid, userData);
        if (profile.role != UserRole.student) {
          throw AppException.permissionDenied();
        }

        final menuData = menuSnap.data();
        if (!menuSnap.exists || menuData == null) {
          throw AppException.menuUnavailable();
        }
        final menu = MenuModel.fromMap(menuId, menuData);

        // 2. Contrôles métier (doublon, disponibilité, stock, solde).
        OrderRules.validate(
          menu: menu,
          solde: profile.solde,
          alreadyOrdered: orderSnap.exists,
        );

        // 3. Écritures atomiques.
        final newSolde = OrderRules.newBalance(profile.solde, menu.prix);
        tx.update(userRef, {'solde': newSolde, 'lastOpId': orderId});
        tx.update(menuRef, {
          'stockRestant': menu.stockRestant - 1,
          'lastOrderId': orderId,
        });
        tx.set(orderRef, {
          'studentId': uid,
          'menuId': menu.id,
          'nomPlat': menu.nomPlat,
          'prix': menu.prix,
          'service': menu.service,
          'dateService': menu.dateKey,
          'dateCommande': FieldValue.serverTimestamp(),
          'statut': OrderStatus.commandee,
          'ticketId': qrToken,
          'reference': reference,
        });
        tx.set(ticketRef, {
          'commandeId': orderId,
          'studentId': uid,
          'qrToken': qrToken,
          'statut': TicketStatus.active.name,
          'nomPlat': menu.nomPlat,
          'service': menu.service,
          'dateService': menu.dateKey,
          'reference': reference,
          'creeLe': FieldValue.serverTimestamp(),
        });

        final now = DateTime.now();
        return OrderReceipt(
          order: OrderModel(
            id: orderId,
            studentId: uid,
            menuId: menu.id,
            nomPlat: menu.nomPlat,
            prix: menu.prix,
            service: menu.service,
            dateService: menu.dateKey,
            dateCommande: now,
            statut: OrderStatus.commandee,
            ticketId: qrToken,
            reference: reference,
          ),
          ticket: TicketModel(
            id: qrToken,
            commandeId: orderId,
            studentId: uid,
            statut: TicketStatus.active,
            nomPlat: menu.nomPlat,
            service: menu.service,
            dateService: menu.dateKey,
            reference: reference,
          ),
          nouveauSolde: newSolde,
        );
      }),
    );
  }

  @override
  Stream<List<OrderModel>> historique() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream<List<OrderModel>>.error(AppException.unauthenticated());
    }
    return mapStreamErrors(
      _db
          .collection(FirestorePaths.commandes)
          .where('studentId', isEqualTo: uid)
          .orderBy('dateCommande', descending: true)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((d) => OrderModel.fromMap(d.id, d.data()))
                .toList(),
          ),
    );
  }

  @override
  Stream<List<OrderModel>> commandesGestion({int limite = 100}) {
    if (_auth.currentUser == null) {
      return Stream<List<OrderModel>>.error(AppException.unauthenticated());
    }
    return mapStreamErrors(
      _db
          .collection(FirestorePaths.commandes)
          .orderBy('dateCommande', descending: true)
          .limit(limite)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((d) => OrderModel.fromMap(d.id, d.data()))
                .toList(),
          ),
    );
  }

  @override
  Stream<TicketModel?> ticket(String ticketId) {
    return mapStreamErrors(
      _db.collection(FirestorePaths.tickets).doc(ticketId).snapshots().map((
        snap,
      ) {
        final data = snap.data();
        if (!snap.exists || data == null) return null;
        return TicketModel.fromMap(snap.id, data);
      }),
    );
  }
}
