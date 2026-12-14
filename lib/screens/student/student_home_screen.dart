import 'package:flutter/material.dart';

import '../../models/menu_model.dart';
import '../../models/user_model.dart';
import '../../services/menu_service.dart';
import 'meal_selection_screen.dart';

class StudentHomeScreen extends StatelessWidget {
  final UserModel user;
  final MenuService menuService;
  final VoidCallback onLogout;

  const StudentHomeScreen({
    super.key,
    required this.user,
    required this.menuService,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.restaurant_menu,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'ABINCI',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: StreamBuilder<List<MenuModel>>(
        stream: menuService.menusDuJour(),
        builder: (context, snapshot) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                'Restaurant universitaire de l’EMIG',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                'Bonjour, ${user.nom}',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),
              _SoldeCard(user: user),
              const SizedBox(height: 28),
              Text(
                'Menus du jour',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (snapshot.hasError)
                const _MenuMessage(
                  icon: Icons.cloud_off_outlined,
                  message:
                      'Impossible de charger le menu. Réessayez plus tard.',
                )
              else if (!snapshot.hasData)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Builder(
                  builder: (context) {
                    final menus = snapshot.data!;
                    final dejeuner = menus
                        .where((menu) => menu.service == 'midi')
                        .toList();
                    final diner = menus
                        .where((menu) => menu.service == 'soir')
                        .toList();

                    if (menus.isEmpty) {
                      return const _MenuMessage(
                        icon: Icons.restaurant_menu,
                        message: "Aucun menu publié pour aujourd'hui.",
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (dejeuner.isNotEmpty) ...[
                          const _SectionTitle('Déjeuner'),
                          ...dejeuner.map((menu) => _MenuCard(menu: menu)),
                        ],
                        if (diner.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const _SectionTitle('Dîner'),
                          ...diner.map((menu) => _MenuCard(menu: menu)),
                        ],
                      ],
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SoldeCard extends StatelessWidget {
  final UserModel user;
  const _SoldeCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A4B8C),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Solde disponible',
                  style: TextStyle(color: Color(0xFFEAF1FA)),
                ),
              ),
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${user.solde.toStringAsFixed(0)} FCFA',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0x5587A5C9))),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  color: Color(0xFFEAF1FA),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    user.email,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFEAF1FA)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuMessage extends StatelessWidget {
  final IconData icon;
  final String message;

  const _MenuMessage({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD0D7E2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final MenuModel menu;
  const _MenuCard({required this.menu});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              menu.nomPlat,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (menu.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                menu.description,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '${menu.prix.toStringAsFixed(0)} FCFA',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                _StockBadge(menu: menu),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: menu.disponible
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MealSelectionScreen(menu: menu),
                        ),
                      )
                    : null,
                child: const Text('Commander ce repas'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  final MenuModel menu;
  const _StockBadge({required this.menu});

  @override
  Widget build(BuildContext context) {
    final color = menu.disponible
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.error;
    final background = menu.disponible
        ? const Color(0xFFEAF1FA)
        : const Color(0xFFFCEBED);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        menu.disponible ? '${menu.stockRestant} disponibles' : 'Épuisé',
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
