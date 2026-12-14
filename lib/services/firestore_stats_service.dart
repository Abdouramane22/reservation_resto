import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_paths.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/date_keys.dart';
import '../models/daily_stats.dart';
import '../models/order_model.dart';
import 'stats_service.dart';

/// Statistiques du gérant.
///
/// - `servis` (total / midi / soir) vient de `stats/{jour}`, incrémenté dans la
///   transaction de validation du ticket (donc cohérent avec les tickets utilisés).
/// - `commandes` et `annulees` sont comptées à la volée sur `commandes`
///   (requêtes d'agrégation) : elles ne peuvent pas diverger des données réelles.
class FirestoreStatsService implements StatsService {
  FirestoreStatsService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<int> _count(String dateKey, {String? statut}) async {
    Query<Map<String, dynamic>> q = _db
        .collection(FirestorePaths.commandes)
        .where('dateService', isEqualTo: dateKey);
    if (statut != null) q = q.where('statut', isEqualTo: statut);
    final agg = await q.count().get();
    return agg.count ?? 0;
  }

  Future<List<DailyStats>> _compute(
    List<String> keys,
    Map<String, Map<String, dynamic>> statDocs,
  ) async {
    final counts = await Future.wait(
      keys.map(
        (k) async =>
            (await _count(k), await _count(k, statut: OrderStatus.annulee)),
      ),
    );
    return [
      for (var i = 0; i < keys.length; i++)
        DailyStats(
          dateKey: keys[i],
          commandes: counts[i].$1,
          annulees: counts[i].$2,
          servis: (statDocs[keys[i]]?['servis'] as num?)?.toInt() ?? 0,
          servisMidi: (statDocs[keys[i]]?['servisMidi'] as num?)?.toInt() ?? 0,
          servisSoir: (statDocs[keys[i]]?['servisSoir'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  @override
  Stream<List<DailyStats>> parJour({int jours = 7}) {
    assert(jours >= 1 && jours <= 30, 'whereIn est limité à 30 valeurs');
    final keys = lastDayKeys(jours);
    late final StreamController<List<DailyStats>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? sub;
    Timer? timer;
    var docs = <String, Map<String, dynamic>>{};
    var disposed = false;

    Future<void> refresh() async {
      try {
        final result = await _compute(keys, docs);
        if (!disposed) controller.add(result);
      } catch (e) {
        if (!disposed) controller.addError(mapFirebaseError(e));
      }
    }

    controller = StreamController<List<DailyStats>>(
      onListen: () {
        sub = _db
            .collection(FirestorePaths.stats)
            .where(FieldPath.documentId, whereIn: keys)
            .snapshots()
            .listen(
              (snap) {
                docs = {for (final d in snap.docs) d.id: d.data()};
                refresh();
              },
              onError: (Object e) {
                if (!disposed) controller.addError(mapFirebaseError(e));
              },
            );
        // Les compteurs de commandes ne sont pas temps réel : rafraîchis toutes les 30 s.
        timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
      },
      onCancel: () {
        disposed = true;
        sub?.cancel();
        timer?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<int> repasDisponibles(DateTime jour) async {
    try {
      final snap = await _db
          .collection(FirestorePaths.menus)
          .where('dateKey', isEqualTo: dateKeyOf(jour))
          .get();
      var total = 0;
      for (final d in snap.docs) {
        final data = d.data();
        if (data['actif'] as bool? ?? true) {
          total += (data['stockRestant'] as num?)?.toInt() ?? 0;
        }
      }
      return total;
    } catch (e) {
      throw mapFirebaseError(e);
    }
  }
}
