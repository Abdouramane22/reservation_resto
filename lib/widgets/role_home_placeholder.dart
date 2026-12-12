import 'package:flutter/material.dart';

import '../models/user_model.dart';

class RoleHomePlaceholder extends StatelessWidget {
  final String titre;
  final UserModel user;
  final VoidCallback onLogout;

  const RoleHomePlaceholder({
    super.key,
    required this.titre,
    required this.user,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final isManager = user.role == UserRole.manager;
    final colors = Theme.of(context).colorScheme;
    final features = isManager
        ? [
            (Icons.restaurant_menu, 'Gestion des menus'),
            (Icons.groups_outlined, 'Suivi des étudiants'),
            (Icons.bar_chart_outlined, 'Statistiques du restaurant'),
          ]
        : [
            (Icons.qr_code_scanner, 'Scan des tickets QR'),
            (Icons.fact_check_outlined, 'Validation des retraits'),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titre),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            shrinkWrap: true,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isManager ? Icons.dashboard_outlined : Icons.qr_code_2,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Bonjour, ${user.nom}',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isManager
                          ? 'Votre espace de gestion du restaurant universitaire.'
                          : 'Votre espace de validation des repas au comptoir.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: const Color(0xFFEAF1FA)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isManager ? 'Outils de gestion' : 'Outils du comptoir',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ...features.map(
                (feature) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(feature.$1, color: colors.primary),
                    title: Text(feature.$2),
                    trailing: const Icon(Icons.lock_clock_outlined, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ces outils seront disponibles dans une prochaine version.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
