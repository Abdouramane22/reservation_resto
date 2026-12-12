import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../services/order_service.dart';
import 'ticket_screen.dart';

class HistoryScreen extends StatelessWidget {
  final String studentId;
  final OrderService orderService;
  const HistoryScreen({
    super.key,
    required this.studentId,
    required this.orderService,
  });

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _ouvrirTicket(BuildContext context, OrderModel c) async {
    final ticket = await orderService.ticketDe(c.id);
    if (ticket == null || !context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TicketScreen(commande: c, ticket: ticket),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes commandes')),
      body: FutureBuilder<List<OrderModel>>(
        future: orderService.historique(studentId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger l\'historique.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final commandes = snapshot.data!;
          if (commandes.isEmpty) {
            return const Center(child: Text('Aucune commande pour le moment'));
          }
          return ListView.separated(
            itemCount: commandes.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final c = commandes[i];
              return ListTile(
                leading: const Icon(Icons.qr_code_2),
                title: Text(c.nomPlat),
                subtitle: Text(
                  '${_date(c.date)} · ${c.service} · '
                  '${c.prix.toStringAsFixed(0)} FCFA',
                ),
                trailing: Text(c.statut == 'servie' ? 'Servi' : 'À retirer'),
                onTap: () => _ouvrirTicket(context, c),
              );
            },
          );
        },
      ),
    );
  }
}
