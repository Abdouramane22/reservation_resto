import '../models/daily_stats.dart';

abstract class StatsService {
  /// Statistiques des [jours] derniers jours, ordre chronologique.
  Stream<List<DailyStats>> parJour({int jours = 7});

  /// Somme des stocks restants des menus actifs du jour.
  Future<int> repasDisponibles(DateTime jour);
}
