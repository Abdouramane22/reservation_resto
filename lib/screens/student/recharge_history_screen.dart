import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/recharge_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/wallet_service.dart';
import '../../widgets/common_widgets.dart';

class RechargeHistoryScreen extends StatefulWidget {
  const RechargeHistoryScreen({super.key});

  @override
  State<RechargeHistoryScreen> createState() => _RechargeHistoryScreenState();
}

class _RechargeHistoryScreenState extends State<RechargeHistoryScreen> {
  late final AuthService _auth = context.read<AuthService>();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Historique des recharges')),
    body: StreamBuilder<UserModel?>(
      stream: _auth.utilisateurStream,
      initialData: _auth.utilisateurCourant,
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
        final user = snapshot.data;
        if (user == null) return const LoadingBox();
        return _RechargeHistory(userId: user.uid);
      },
    ),
  );
}

class _RechargeHistory extends StatefulWidget {
  final String userId;
  const _RechargeHistory({required this.userId});

  @override
  State<_RechargeHistory> createState() => _RechargeHistoryState();
}

class _RechargeHistoryState extends State<_RechargeHistory> {
  late final Stream<List<RechargeModel>> _stream = context
      .read<WalletService>()
      .recharges(studentId: widget.userId, limite: 100);

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Crédits ajoutés à votre compte',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 12),
      StreamBody<List<RechargeModel>>(
        stream: _stream,
        emptyIcon: Icons.account_balance_wallet_outlined,
        emptyMessage: 'Aucune recharge enregistrée.',
        builder: (context, list) => Column(
          children: [
            for (final item in list)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.success,
                  ),
                  title: Text(
                    '+ ${formatFcfa(item.montant)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(formatDateTimeFr(item.date)),
                  trailing: const Text('Confirmée'),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
