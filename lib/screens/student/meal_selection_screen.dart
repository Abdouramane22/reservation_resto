import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/menu_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import 'order_confirmation_screen.dart';

/// Sélection du repas (maquette 6) : détail, stock, solde.
class MealSelectionScreen extends StatelessWidget {
  final MenuModel menu;
  const MealSelectionScreen({super.key, required this.menu});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Sélection du repas')),
      body: StreamBuilder<UserModel?>(
        stream: auth.utilisateurStream,
        initialData: auth.utilisateurCourant,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: MessageCard(
                icon: Icons.cloud_off_outlined,
                color: AppColors.error,
                message: userMessage(snapshot.error!),
              ),
            );
          }
          if (!snapshot.hasData) return const LoadingBox();
          final solde = snapshot.data?.solde ?? 0;
          final suffisant = solde >= menu.prix;
          final peutCommander = menu.disponible && suffisant;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Row(
                children: [
                  StatusPill(label: serviceLabel(menu.service)),
                  const SizedBox(width: 8),
                  Text(
                    formatDateFr(menu.date),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                menu.nomPlat,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (menu.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  menu.description,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.muted, height: 1.5),
                ),
              ],
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      InfoRow(
                        label: 'Prix',
                        value: formatFcfa(menu.prix),
                        strong: true,
                      ),
                      const Divider(),
                      InfoRow(
                        label: 'Disponibilité',
                        value: menu.disponible
                            ? '${menu.stockRestant} restants'
                            : 'Épuisé',
                      ),
                      InfoRow(label: 'Votre solde', value: formatFcfa(solde)),
                    ],
                  ),
                ),
              ),
              if (!menu.disponible) ...[
                const SizedBox(height: 16),
                const MessageCard(
                  icon: Icons.block,
                  color: AppColors.error,
                  message: 'Ce repas est épuisé ou indisponible.',
                ),
              ] else if (!suffisant) ...[
                const SizedBox(height: 16),
                MessageCard(
                  icon: Icons.account_balance_wallet_outlined,
                  color: AppColors.warning,
                  message:
                      'Solde insuffisant : il vous manque ${formatFcfa(menu.prix - solde)}. Rechargez auprès du gérant.',
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Commander ce repas',
                icon: Icons.shopping_bag_outlined,
                onPressed: peutCommander
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OrderConfirmationScreen(menu: menu),
                        ),
                      )
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
