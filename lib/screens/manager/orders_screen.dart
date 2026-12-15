import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../widgets/common_widgets.dart';
import '../student/ticket_qr_screen.dart';

class ManagerOrdersScreen extends StatefulWidget {
  const ManagerOrdersScreen({super.key});

  @override
  State<ManagerOrdersScreen> createState() => _ManagerOrdersScreenState();
}

class _ManagerOrdersScreenState extends State<ManagerOrdersScreen> {
  late final Stream<List<OrderModel>> _orders = context
      .read<OrderService>()
      .commandesGestion();
  String _filter = 'Toutes';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Commandes')),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              for (final label in ['Toutes', 'À retirer', 'Servies']) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _filter == label,
                    onSelected: (_) => setState(() => _filter = label),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: StreamBody<List<OrderModel>>(
            stream: _orders,
            emptyIcon: Icons.receipt_long_outlined,
            emptyMessage: 'Aucune commande enregistrée.',
            builder: (context, orders) {
              final filtered = orders
                  .where(
                    (o) => switch (_filter) {
                      'À retirer' => o.aRetirer,
                      'Servies' => o.servie,
                      _ => true,
                    },
                  )
                  .toList();
              if (filtered.isEmpty) {
                return const Center(
                  child: Text('Aucune commande dans cette vue.'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final order = filtered[index];
                  return Card(
                    child: ListTile(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TicketQrScreen(ticketId: order.ticketId),
                        ),
                      ),
                      leading: Icon(
                        order.servie
                            ? Icons.check_circle_outline
                            : Icons.pending_actions_outlined,
                        color: order.servie
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      title: Text(
                        order.nomPlat,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${order.reference} · ${order.dateService} · '
                        '${serviceLabel(order.service)}\n'
                        'Étudiant : ${order.studentId}\n'
                        '${formatDateTimeFr(order.dateCommande)}',
                      ),
                      isThreeLine: true,
                      trailing: Text(order.servie ? 'Servie' : 'À retirer'),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
