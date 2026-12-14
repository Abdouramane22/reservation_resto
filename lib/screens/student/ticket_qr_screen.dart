import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/ticket_model.dart';
import '../../services/order_service.dart';
import '../../widgets/common_widgets.dart';

/// Ticket QR personnel (maquette 8) : le statut se met à jour en temps réel.
class TicketQrScreen extends StatefulWidget {
  final String ticketId;
  final TicketModel? initial;
  const TicketQrScreen({super.key, required this.ticketId, this.initial});

  @override
  State<TicketQrScreen> createState() => _TicketQrScreenState();
}

class _TicketQrScreenState extends State<TicketQrScreen> {
  late final Stream<TicketModel?> _stream = context.read<OrderService>().ticket(
    widget.ticketId,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon ticket')),
      body: StreamBuilder<TicketModel?>(
        stream: _stream,
        initialData: widget.initial,
        builder: (context, snapshot) {
          if (snapshot.hasError && snapshot.data == null) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: MessageCard(
                icon: Icons.cloud_off_outlined,
                color: AppColors.accent,
                message: snapshot.error.toString(),
              ),
            );
          }
          final ticket = snapshot.data;
          if (ticket == null) {
            return snapshot.connectionState == ConnectionState.waiting
                ? const LoadingBox()
                : const Padding(
                    padding: EdgeInsets.all(20),
                    child: MessageCard(
                      icon: Icons.search_off,
                      message: 'Ticket introuvable.',
                    ),
                  );
          }
          final active = ticket.statut == TicketStatus.active;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Center(
                child: switch (ticket.statut) {
                  TicketStatus.active => const StatusPill(
                    label: 'Valide — à retirer',
                  ),
                  TicketStatus.used => const StatusPill(
                    label: 'Repas retiré',
                    color: AppColors.muted,
                    background: Color(0xFFEEEEEE),
                  ),
                  TicketStatus.cancelled => const StatusPill.error(
                    'Ticket annulé',
                  ),
                  TicketStatus.expired => const StatusPill.error(
                    'Ticket expiré',
                  ),
                },
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Opacity(
                    opacity: active ? 1 : 0.25,
                    child: QrImageView(
                      data: ticket.qrPayload,
                      size: 240,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      InfoRow(
                        label: 'Référence',
                        value: ticket.reference,
                        strong: true,
                      ),
                      const Divider(),
                      InfoRow(label: 'Repas', value: ticket.nomPlat),
                      InfoRow(
                        label: 'Service',
                        value: serviceLabel(ticket.service),
                      ),
                      if (isValidDateKey(ticket.dateService))
                        InfoRow(
                          label: 'Date',
                          value: formatDateFr(parseDateKey(ticket.dateService)),
                        ),
                      if (ticket.usedAt != null)
                        InfoRow(
                          label: 'Retiré le',
                          value: formatDateTimeFr(ticket.usedAt!),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                active
                    ? 'Ce QR code est strictement personnel et ne peut être utilisé qu’une seule fois.'
                    : 'Ce ticket ne peut plus être utilisé.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          );
        },
      ),
    );
  }
}
