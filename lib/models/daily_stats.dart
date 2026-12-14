/// Statistiques d'une journée de service.
class DailyStats {
  final String dateKey;
  final int commandes;
  final int servis;
  final int annulees;
  final int servisMidi;
  final int servisSoir;

  const DailyStats({
    required this.dateKey,
    this.commandes = 0,
    this.servis = 0,
    this.annulees = 0,
    this.servisMidi = 0,
    this.servisSoir = 0,
  });

  /// Commandes valides restant à retirer.
  int get enAttente => (commandes - servis - annulees).clamp(0, 1 << 30);
}
