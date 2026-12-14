import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/recharge_model.dart';
import '../../models/user_model.dart';
import '../../services/business_rules.dart';
import '../../services/wallet_service.dart';
import '../../widgets/common_widgets.dart';

/// Rechargement du solde d'un étudiant (maquette 14).
class RechargeScreen extends StatefulWidget {
  final UserModel student;
  const RechargeScreen({super.key, required this.student});

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  final _amount = TextEditingController();
  late final WalletService _wallet = context.read<WalletService>();
  late final Stream<List<RechargeModel>> _history = _wallet.recharges(
    studentId: widget.student.uid,
    limite: 10,
  );
  late int _solde = widget.student.solde;
  bool _loading = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _recharge() async {
    if (_loading) return;
    final montant = int.tryParse(_amount.text.trim());
    if (montant == null) {
      setState(() {
        _error = 'Entrez un montant en FCFA.';
        _success = null;
      });
      return;
    }
    try {
      WalletRules.validateAmount(montant);
    } on AppException catch (e) {
      setState(() {
        _error =
            '${e.message} (entre 1 et ${formatFcfa(WalletRules.maxRecharge)})';
        _success = null;
      });
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Confirmer la recharge',
      message:
          'Créditer ${formatFcfa(montant)} sur le compte de ${widget.student.nom} ?',
      confirmLabel: 'Recharger',
    );
    if (!ok || !mounted) return;

    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });
    try {
      final result = await _wallet.recharger(
        studentId: widget.student.uid,
        montant: montant,
      );
      if (!mounted) return;
      setState(() {
        _solde = result.nouveauSolde;
        _success =
            'Recharge de ${formatFcfa(montant)} effectuée. Nouveau solde : ${formatFcfa(result.nouveauSolde)}.';
        _amount.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    return Scaffold(
      appBar: AppBar(title: const Text('Rechargement')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  InfoRow(label: 'Étudiant', value: student.nom, strong: true),
                  InfoRow(label: 'E-mail', value: student.email),
                  const Divider(),
                  InfoRow(
                    label: 'Solde actuel',
                    value: formatFcfa(_solde),
                    strong: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Montant à créditer (FCFA)',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final v in const [500, 1000, 2000, 5000])
                ActionChip(
                  label: Text(formatFcfa(v)),
                  onPressed: _loading
                      ? null
                      : () => setState(() => _amount.text = '$v'),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            MessageCard(
              icon: Icons.error_outline,
              color: AppColors.accent,
              message: _error!,
            ),
          ],
          if (_success != null) ...[
            const SizedBox(height: 14),
            MessageCard(icon: Icons.check_circle_outline, message: _success!),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Recharger le compte',
            icon: Icons.add_card,
            loading: _loading,
            onPressed: _recharge,
          ),
          const SizedBox(height: 28),
          Text(
            'Dernières recharges',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          StreamBody<List<RechargeModel>>(
            stream: _history,
            emptyIcon: Icons.history,
            emptyMessage: 'Aucune recharge pour cet étudiant.',
            builder: (context, list) => Column(
              children: [
                for (final r in list)
                  RechargeTile(recharge: r, showStudent: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne d'historique de recharge.
class RechargeTile extends StatelessWidget {
  final RechargeModel recharge;
  final bool showStudent;
  const RechargeTile({
    super.key,
    required this.recharge,
    this.showStudent = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.add_circle_outline, color: AppColors.primary),
        title: Text(
          '+ ${formatFcfa(recharge.montant)}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          showStudent
              ? '${recharge.studentNom} · ${formatDateTimeFr(recharge.date)}'
              : formatDateTimeFr(recharge.date),
        ),
      ),
    );
  }
}
