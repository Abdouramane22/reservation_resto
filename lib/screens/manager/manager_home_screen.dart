import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/daily_stats.dart';
import '../../models/user_model.dart';
import '../../services/stats_service.dart';
import '../../widgets/common_widgets.dart';
import 'menu_management_screen.dart';
import 'recharges_history_screen.dart';
import 'statistics_screen.dart';
import 'students_screen.dart';

/// Tableau de bord du gérant (maquette 11).
class ManagerHomeScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onLogout;
  const ManagerHomeScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  late final StatsService _stats;
  late final Stream<List<DailyStats>> _today;
  Timer? _timer;
  int? _available;

  @override
  void initState() {
    super.initState();
    _stats = context.read<StatsService>();
    _today = _stats.parJour(jours: 1);
    _refreshAvailable();
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _refreshAvailable(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshAvailable() async {
    try {
      final value = await _stats.repasDisponibles(DateTime.now());
      if (mounted) setState(() => _available = value);
    } catch (_) {
      // Le compteur reste à sa dernière valeur ; l'erreur est visible ailleurs.
    }
  }

  void _open(Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .then((_) => _refreshAvailable());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AbinciAppBarTitle(suffix: 'Gérant'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          HeaderCard(
            icon: Icons.dashboard_outlined,
            title: 'Bonjour, ${widget.user.nom}',
            subtitle: 'Votre espace de gestion du restaurant universitaire.',
          ),
          const SizedBox(height: 24),
          Text(
            "Aujourd'hui",
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          StreamBody<List<DailyStats>>(
            stream: _today,
            builder: (context, list) {
              final d = list.isEmpty
                  ? const DailyStats(dateKey: '')
                  : list.last;
              return GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  _Kpi(label: 'Repas commandés', value: '${d.commandes}'),
                  _Kpi(label: 'Repas servis', value: '${d.servis}'),
                  _Kpi(
                    label: 'Repas disponibles',
                    value: _available == null ? '…' : '$_available',
                  ),
                  _Kpi(
                    label: 'Commandes annulées',
                    value: '${d.annulees}',
                    alert: d.annulees > 0,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Outils de gestion',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ToolTile(
            icon: Icons.restaurant_menu,
            title: 'Gestion des menus',
            subtitle: 'Créer, modifier, activer et gérer les stocks',
            onTap: () => _open(const MenuManagementScreen()),
          ),
          ToolTile(
            icon: Icons.groups_outlined,
            title: 'Étudiants et recharges',
            subtitle:
                'Rechercher un étudiant, consulter et recharger son solde',
            onTap: () => _open(const StudentsScreen()),
          ),
          ToolTile(
            icon: Icons.history,
            title: 'Historique des recharges',
            subtitle: 'Toutes les opérations de recharge',
            onTap: () => _open(const RechargesHistoryScreen()),
          ),
          ToolTile(
            icon: Icons.bar_chart_outlined,
            title: 'Statistiques',
            subtitle: 'Commandes et repas servis par jour et par service',
            onTap: () => _open(const StatisticsScreen()),
          ),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final bool alert;
  const _Kpi({required this.label, required this.value, this.alert = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: alert ? AppColors.accent : AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
