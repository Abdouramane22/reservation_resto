import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/firestore_paths.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/network_guard.dart';
import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../models/results.dart';
import '../models/ticket_model.dart';
import 'business_rules.dart';
import 'ticket_service.dart';

class FirestoreTicketService implements TicketService {
  FirestoreTicketService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  static const _notAbinci = TicketCheck(
    verdict: TicketVerdict.invalide,
    message: 'Ticket invalide : ce QR code n’est pas un ticket ABINCI.',
  );

  CollectionReference<Map<String, dynamic>> get _tickets =>
      _db.collection(FirestorePaths.tickets);
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection(FirestorePaths.commandes);

  /// Les identifiants vides sont invalides pour `doc()` : on les neutralise.
  static String _safeId(String id) => id.isEmpty ? '_invalid_' : id;

  @override
  Future<TicketCheck> verifier(String qrPayload) async {
    final token = TicketModel.tokenFromPayload(qrPayload);
    if (token == null) return _notAbinci;
    if (_auth.currentUser == null) throw AppException.unauthenticated();

    return NetworkGuard.run(() async {
      const server = GetOptions(source: Source.server);
      final tSnap = await _tickets.doc(token).get(server);
      final tData = tSnap.data();
      if (!tSnap.exists || tData == null) return TicketRules.evaluate();
      final ticket = TicketModel.fromMap(tSnap.id, tData);

      final oSnap = await _orders.doc(_safeId(ticket.commandeId)).get(server);
      final oData = oSnap.data();
      final order = (oSnap.exists && oData != null)
          ? OrderModel.fromMap(oSnap.id, oData)
          : null;
      return TicketRules.evaluate(ticket: ticket, order: order);
    });
  }

  @override
  Future<TicketCheck> validerRetrait(String qrPayload) async {
    final token = TicketModel.tokenFromPayload(qrPayload);
    if (token == null) return _notAbinci;
    final staff = _auth.currentUser;
    if (staff == null) throw AppException.unauthenticated();

    return NetworkGuard.run(
      () => _db.runTransaction<TicketCheck>((tx) async {
        // Lectures : ticket, commande, compteur du jour.
        final tRef = _tickets.doc(token);
        final tSnap = await tx.get(tRef);
        final tData = tSnap.data();
        if (!tSnap.exists || tData == null) return TicketRules.evaluate();
        final ticket = TicketModel.fromMap(tSnap.id, tData);

        final oRef = _orders.doc(_safeId(ticket.commandeId));
        final oSnap = await tx.get(oRef);
        final oData = oSnap.data();
        final order = (oSnap.exists && oData != null)
            ? OrderModel.fromMap(oSnap.id, oData)
            : null;

        final sRef = _db
            .collection(FirestorePaths.stats)
            .doc(_safeId(ticket.dateService));
        final sSnap = await tx.get(sRef);

        // Contrôles : tout résultat autre que « valide » n'écrit rien.
        final check = TicketRules.evaluate(ticket: ticket, order: order);
        if (check.verdict != TicketVerdict.valide) return check;

        // Écritures atomiques : ticket, commande, statistiques.
        final stats = sSnap.data() ?? const <String, dynamic>{};
        final servis = (stats['servis'] as num?)?.toInt() ?? 0;
        final midi = (stats['servisMidi'] as num?)?.toInt() ?? 0;
        final soir = (stats['servisSoir'] as num?)?.toInt() ?? 0;
        final isMidi = ticket.service == MealService.midi;

        tx.update(tRef, {
          'statut': TicketStatus.used.name,
          'usedAt': FieldValue.serverTimestamp(),
          'scannePar': staff.uid,
        });
        tx.update(oRef, {
          'statut': OrderStatus.servie,
          'servieLe': FieldValue.serverTimestamp(),
        });
        tx.set(sRef, {
          'dateKey': ticket.dateService,
          'servis': servis + 1,
          'servisMidi': midi + (isMidi ? 1 : 0),
          'servisSoir': soir + (isMidi ? 0 : 1),
          'lastTicketId': token,
          'maj': FieldValue.serverTimestamp(),
        });

        return TicketCheck(
          verdict: TicketVerdict.servi,
          ticket: ticket.copyWith(
            statut: TicketStatus.used,
            usedAt: DateTime.now(),
            scannePar: staff.uid,
          ),
          message: 'Retrait validé : le repas peut être remis.',
        );
      }),
    );
  }

  @override
  Stream<List<TicketModel>> validationsRecentes({int limite = 30}) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream<List<TicketModel>>.error(AppException.unauthenticated());
    }
    return mapStreamErrors(
      _tickets
          .where('scannePar', isEqualTo: uid)
          .orderBy('usedAt', descending: true)
          .limit(limite)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((d) => TicketModel.fromMap(d.id, d.data()))
                .toList(),
          ),
    );
  }
}
