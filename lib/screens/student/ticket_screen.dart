import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/order_model.dart';
import '../../models/ticket_model.dart';

class TicketScreen extends StatelessWidget {
  final OrderModel commande;
  const TicketScreen({super.key, required this.commande});

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon ticket')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: QrImageView(
                  data: '${TicketModel.payloadPrefix}${commande.ticketId}',
                  size: 240,
                ),
              ),
              const SizedBox(height: 24),
              Text(commande.nomPlat, style: texte.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Service du ${commande.service} · '
                '${commande.prix.toStringAsFixed(0)} FCFA',
              ),
              const SizedBox(height: 12),
              Chip(
                label: Text(commande.servie ? 'Déjà servi' : 'Valide'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Présentez ce code à l\'agent au comptoir.\n'
                'Il ne peut être utilisé qu\'une seule fois.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
