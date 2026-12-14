import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../widgets/common_widgets.dart';
import 'ticket_qr_screen.dart';

/// Historique des commandes de l'étudiant (maquette 10).
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late final Stream<List<OrderModel>> _stream = context
      .read<OrderService>()
      .historique();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AbinciAppBarTitle(suffix: 'Mes tickets')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            'Historique des commandes',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          StreamBody<List<OrderModel>>(
            stream: _stream,
            emptyIcon: Icons.receipt_long_outlined,
            emptyMessage: 'Aucune commande pour le moment.',
            builder: (context, orders) => Column(
              children: [for (final o in orders) _OrderTile(order: o)],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final OrderModel order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final date = isValidDateKey(order.dateService)
        ? formatDateFr(parseDateKey(order.dateService))
        : '';
    final StatusPill pill = switch (order.statut) {
      OrderStatus.servie => const StatusPill(
        label: 'Retirée',
        color: AppColors.muted,
        background: Color(0xFFEEEEEE),
      ),
      OrderStatus.annulee => const StatusPill.error('Annulée'),
      _ => const StatusPill(label: 'À retirer'),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TicketQrScreen(ticketId: order.ticketId),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.nomPlat,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$date · ${serviceLabel(order.service)} · ${order.reference}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatFcfa(order.prix),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  pill,
                  const SizedBox(height: 8),
                  const Icon(Icons.qr_code_2, color: AppColors.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
