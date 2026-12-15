import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/results.dart';
import '../../widgets/common_widgets.dart';
import 'ticket_qr_screen.dart';

/// Commande réussie (maquette 8).
class OrderSuccessScreen extends StatelessWidget {
  final OrderReceipt receipt;
  const OrderSuccessScreen({super.key, required this.receipt});

  @override
  Widget build(BuildContext context) {
    final order = receipt.order;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).popUntil((r) => r.isFirst);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 24),
              const Center(
                child: Icon(
                  Icons.check_circle,
                  size: 84,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Commande confirmée',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Présentez votre ticket QR au comptoir pour retirer votre repas.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      InfoRow(
                        label: 'Référence',
                        value: order.reference,
                        strong: true,
                      ),
                      const Divider(),
                      InfoRow(label: 'Repas', value: order.nomPlat),
                      InfoRow(
                        label: 'Montant débité',
                        value: formatFcfa(order.prix),
                      ),
                      InfoRow(
                        label: 'Nouveau solde',
                        value: formatFcfa(receipt.nouveauSolde),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Voir mon ticket QR',
                icon: Icons.qr_code_2,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TicketQrScreen(
                      ticketId: receipt.ticket.id,
                      initial: receipt.ticket,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((r) => r.isFirst),
                  child: const Text("Retour à l'accueil"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
