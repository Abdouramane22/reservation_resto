import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/ticket_model.dart';
import '../../models/user_model.dart';
import '../../services/ticket_service.dart';
import '../../widgets/common_widgets.dart';
import '../auth/profile_screen.dart';
import '../shared/notifications_screen.dart';
import 'scanner_screen.dart';

/// Tableau de bord de l'agent : accès au scanner et dernières validations.
class AgentHomeScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onLogout;
  const AgentHomeScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<AgentHomeScreen> createState() => _AgentHomeScreenState();
}

class _AgentHomeScreenState extends State<AgentHomeScreen> {
  late final Stream<List<TicketModel>> _recent = context
      .read<TicketService>()
      .validationsRecentes(limite: 15);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AbinciAppBarTitle(suffix: 'Agent'),
        actions: [
          const NotificationButton(),
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileScreen(onLogout: widget.onLogout),
              ),
            ),
          ),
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
            icon: Icons.qr_code_2,
            title: 'Bonjour, ${widget.user.nom}',
            subtitle: 'Votre espace de validation des repas au comptoir.',
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Scanner un ticket',
            icon: Icons.qr_code_scanner,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ScannerScreen()),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Mes dernières validations',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          StreamBody<List<TicketModel>>(
            stream: _recent,
            emptyIcon: Icons.fact_check_outlined,
            emptyMessage: 'Aucune validation pour le moment.',
            builder: (context, list) => Column(
              children: [
                for (final t in list)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(
                        Icons.check_circle,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        t.nomPlat,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${t.reference} · ${serviceLabel(t.service)}'
                        '${t.usedAt == null ? '' : ' · ${formatDateTimeFr(t.usedAt!)}'}',
                      ),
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
