import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/recharge_model.dart';
import '../../services/wallet_service.dart';
import '../../widgets/common_widgets.dart';
import 'recharge_screen.dart';

/// Historique de toutes les recharges.
class RechargesHistoryScreen extends StatefulWidget {
  const RechargesHistoryScreen({super.key});

  @override
  State<RechargesHistoryScreen> createState() => _RechargesHistoryScreenState();
}

class _RechargesHistoryScreenState extends State<RechargesHistoryScreen> {
  late final Stream<List<RechargeModel>> _stream = context
      .read<WalletService>()
      .recharges(limite: 100);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique des recharges')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          StreamBody<List<RechargeModel>>(
            stream: _stream,
            emptyIcon: Icons.history,
            emptyMessage: 'Aucune recharge enregistrée.',
            builder: (context, list) => Column(
              children: [for (final r in list) RechargeTile(recharge: r)],
            ),
          ),
        ],
      ),
    );
  }
}
