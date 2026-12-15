import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/menu_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../widgets/common_widgets.dart';
import 'order_success_screen.dart';

/// Confirmation de commande (maquette 7).
class OrderConfirmationScreen extends StatefulWidget {
  final MenuModel menu;
  const OrderConfirmationScreen({super.key, required this.menu});

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  bool _loading = false;
  String? _error;

  Future<void> _confirm() async {
    if (_loading) return; // protection contre les doubles clics
    final orders = context.read<OrderService>();
    final navigator = Navigator.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final receipt = await orders.commander(widget.menu.id);
      if (!mounted) return;
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderSuccessScreen(receipt: receipt),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = userMessage(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final menu = widget.menu;
    return Scaffold(
      appBar: AppBar(title: const Text('Confirmer la commande')),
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
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Text(
                'Récapitulatif',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      InfoRow(label: 'Repas', value: menu.nomPlat),
                      InfoRow(
                        label: 'Service',
                        value:
                            '${serviceLabel(menu.service)} · ${formatDateFr(menu.date)}',
                      ),
                      const Divider(),
                      InfoRow(label: 'Solde actuel', value: formatFcfa(solde)),
                      InfoRow(
                        label: 'Montant à payer',
                        value: '− ${formatFcfa(menu.prix)}',
                      ),
                      const Divider(),
                      InfoRow(
                        label: 'Solde après commande',
                        value: formatFcfa(solde - menu.prix),
                        strong: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Le montant est débité immédiatement de votre solde virtuel et un ticket QR personnel vous est remis.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
              if (solde < menu.prix) ...[
                const SizedBox(height: 16),
                MessageCard(
                  icon: Icons.account_balance_wallet_outlined,
                  color: AppColors.warning,
                  message:
                      'Solde insuffisant : il vous manque ${formatFcfa(menu.prix - solde)}. Demandez une recharge au gérant.',
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                MessageCard(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  message: _error!,
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Confirmer et payer',
                icon: Icons.check_circle_outline,
                loading: _loading,
                onPressed: solde >= menu.prix ? _confirm : null,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Annuler'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
