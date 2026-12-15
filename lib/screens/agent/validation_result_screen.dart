import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/results.dart';
import '../../services/ticket_service.dart';
import '../../widgets/common_widgets.dart';

/// Résultat de la validation d'un ticket (maquette 17).
///
/// 1. `verifier` (lecture seule) affiche le ticket ;
/// 2. le bouton « Valider le retrait » appelle `validerRetrait` (transaction
///    atomique) : même si deux agents valident en même temps, un seul réussit.
class ValidationResultScreen extends StatefulWidget {
  final String payload;
  const ValidationResultScreen({super.key, required this.payload});

  @override
  State<ValidationResultScreen> createState() => _ValidationResultScreenState();
}

class _ValidationResultScreenState extends State<ValidationResultScreen> {
  late final TicketService _tickets = context.read<TicketService>();
  TicketCheck? _check;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final check = await _tickets.verifier(widget.payload);
      if (!mounted) return;
      setState(() => _check = check);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _validate() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final check = await _tickets.validerRetrait(widget.payload);
      if (!mounted) return;
      setState(() => _check = check);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Validation du ticket')),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final check = _check;
    if (check == null) {
      if (_error != null) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: MessageCard(
            icon: Icons.cloud_off_outlined,
            color: AppColors.error,
            message: _error!,
            action: FilledButton(
              onPressed: _verify,
              child: const Text('Réessayer'),
            ),
          ),
        );
      }
      return const LoadingBox();
    }

    final color = switch (check.verdict) {
      TicketVerdict.valide => AppColors.secondary,
      TicketVerdict.servi => AppColors.success,
      _ => AppColors.error,
    };
    final icon = switch (check.verdict) {
      TicketVerdict.valide => Icons.verified_outlined,
      TicketVerdict.servi => Icons.check_circle,
      TicketVerdict.dejaUtilise => Icons.history_toggle_off,
      TicketVerdict.annule => Icons.block,
      TicketVerdict.invalide => Icons.cancel_outlined,
    };
    final title = switch (check.verdict) {
      TicketVerdict.valide => 'Ticket valide',
      TicketVerdict.servi => 'Retrait validé',
      TicketVerdict.dejaUtilise => 'Ticket déjà utilisé',
      TicketVerdict.annule => 'Ticket annulé',
      TicketVerdict.invalide => 'Ticket invalide',
    };
    final ticket = check.ticket;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 8),
        Icon(icon, size: 84, color: color),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          check.message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.muted),
        ),
        if (ticket != null) ...[
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  InfoRow(label: 'Repas', value: ticket.nomPlat, strong: true),
                  InfoRow(
                    label: 'Service',
                    value: serviceLabel(ticket.service),
                  ),
                  if (isValidDateKey(ticket.dateService))
                    InfoRow(
                      label: 'Date',
                      value: formatDateFr(parseDateKey(ticket.dateService)),
                    ),
                  InfoRow(label: 'Référence', value: ticket.reference),
                  if (ticket.usedAt != null)
                    InfoRow(
                      label: 'Retiré le',
                      value: formatDateTimeFr(ticket.usedAt!),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          MessageCard(
            icon: Icons.error_outline,
            color: AppColors.error,
            message: _error!,
          ),
        ],
        const SizedBox(height: 24),
        if (check.verdict == TicketVerdict.valide)
          PrimaryButton(
            label: 'Valider le retrait',
            icon: Icons.task_alt,
            loading: _loading,
            onPressed: _validate,
          ),
        if (check.verdict == TicketVerdict.valide) const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            onPressed: _loading ? null : () => Navigator.of(context).pop(),
            child: Text(
              check.verdict == TicketVerdict.valide
                  ? 'Annuler'
                  : 'Scanner un autre ticket',
            ),
          ),
        ),
      ],
    );
  }
}
