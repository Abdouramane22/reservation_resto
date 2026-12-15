import '../core/utils/date_keys.dart';
import '../models/daily_stats.dart';
import '../models/menu_model.dart';
import '../models/order_model.dart';
import 'fake_backend.dart';
import 'stats_service.dart';

class FakeStatsService implements StatsService {
  FakeStatsService({required this.backend});

  final FakeBackend backend;

  @override
  Stream<List<DailyStats>> parJour({int jours = 7}) {
    final keys = lastDayKeys(jours, now: backend.clock());
    return backend.orders.stream.map((orders) {
      return [
        for (final k in keys)
          () {
            final day = orders.where((o) => o.dateService == k).toList();
            final servis = day.where((o) => o.statut == OrderStatus.servie);
            return DailyStats(
              dateKey: k,
              commandes: day.length,
              servis: servis.length,
              annulees: day
                  .where((o) => o.statut == OrderStatus.annulee)
                  .length,
              servisMidi: servis
                  .where((o) => o.service == MealService.midi)
                  .length,
              servisSoir: servis
                  .where((o) => o.service == MealService.soir)
                  .length,
            );
          }(),
      ];
    });
  }

  @override
  Future<int> repasDisponibles(DateTime jour) async {
    final key = dateKeyOf(jour);
    return backend.menus.value
        .where((m) => m.dateKey == key && m.actif)
        .fold<int>(0, (sum, m) => sum + m.stockRestant);
  }
}
