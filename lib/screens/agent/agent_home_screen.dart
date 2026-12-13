import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/order_service.dart';

class AgentHomeScreen extends StatefulWidget {
  final UserModel user;
  final OrderService orderService;
  final VoidCallback onLogout;

  const AgentHomeScreen({
    super.key,
    required this.user,
    required this.orderService,
    required this.onLogout,
  });

  @override
  State<AgentHomeScreen> createState() => _AgentHomeScreenState();
}

class _AgentHomeScreenState extends State<AgentHomeScreen> {
  final _tokenController = TextEditingController();
  TicketValidationResult? _result;
  bool _loading = false;

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _validate({String? demoToken}) async {
    final token = demoToken ?? _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() {
        _result = const TicketValidationResult(
          TicketValidationStatus.invalide,
          'Scannez ou saisissez un code QR.',
        );
      });
      return;
    }
    setState(() {
      _loading = true;
      _result = null;
    });
    final result = await widget.orderService.validerTicket(
      qrToken: token,
      agentId: widget.user.uid,
    );
    if (!mounted) return;
    setState(() {
      _result = result;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Validation au comptoir'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.qr_code_scanner,
                          size: 96,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Scanner le ticket étudiant',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Zone prête pour le scanner mobile',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _loading
                            ? null
                            : () => _validate(demoToken: 'ABINCI:DEMO:1'),
                        icon: const Icon(Icons.play_circle_outline),
                        label: const Text('Tester avec un ticket valide'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _tokenController,
                enabled: !_loading,
                decoration: const InputDecoration(
                  labelText: 'Code du ticket',
                  hintText: 'ABINCI:commande-...:étudiant',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
                onSubmitted: (_) => _validate(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _loading ? null : () => _validate(),
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(_loading ? 'Validation...' : 'Valider le ticket'),
                ),
              ),
              if (_result != null) ...[
                const SizedBox(height: 16),
                _ValidationResult(result: _result!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ValidationResult extends StatelessWidget {
  final TicketValidationResult result;
  const _ValidationResult({required this.result});

  @override
  Widget build(BuildContext context) {
    final isValid = result.status == TicketValidationStatus.valide;
    final isUsed = result.status == TicketValidationStatus.dejaUtilise;
    final color = isValid
        ? const Color(0xFF177B61)
        : isUsed
        ? const Color(0xFFE87935)
        : const Color(0xFFC62828);
    final icon = isValid
        ? Icons.check_circle
        : isUsed
        ? Icons.warning_amber
        : Icons.cancel;

    return Card(
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 38),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isValid
                        ? 'Servi'
                        : isUsed
                        ? 'Déjà utilisé'
                        : 'Invalide',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: color, fontWeight: FontWeight.w700),
                  ),
                  Text(result.message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
