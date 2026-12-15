import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_metadata.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/abinci_brand.dart';
import '../../widgets/common_widgets.dart';
import '../student/recharge_history_screen.dart';
import 'forgot_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const ProfileScreen({super.key, required this.onLogout});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final AuthService _auth = context.read<AuthService>();
  late final Stream<UserModel?> _userStream = _auth.utilisateurStream;
  String? _loadedUid;
  String? _loadedName;
  bool _dirty = false;
  bool _saving = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _syncName(UserModel user) {
    if (_loadedUid != user.uid || (!_dirty && _loadedName != user.nom)) {
      _loadedUid = user.uid;
      _loadedName = user.nom;
      _nameController.text = user.nom;
      _dirty = false;
    }
  }

  Future<void> _save(UserModel user) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    if (name == user.nom) {
      setState(() {
        _dirty = false;
        _success = 'Votre nom est déjà à jour.';
        _error = null;
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _success = null;
    });
    try {
      await _auth.modifierNom(name);
      if (!mounted) return;
      setState(() {
        _loadedName = name;
        _dirty = false;
        _success = 'Votre nom a été mis à jour.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _roleLabel(UserRole role) => switch (role) {
    UserRole.student => 'Étudiant',
    UserRole.manager => 'Gérant',
    UserRole.agent => 'Agent',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mon profil')),
    body: StreamBuilder<UserModel?>(
      stream: _userStream,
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
        _syncName(user);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            HeaderCard(
              icon: Icons.person_outline,
              title: user.nom,
              subtitle: '${_roleLabel(user.role)} · Compte ABINCI',
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Informations du compte',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    InfoRow(label: 'Adresse e-mail', value: user.email),
                    InfoRow(label: 'Rôle', value: _roleLabel(user.role)),
                    const SizedBox(height: 8),
                    Text(
                      'Identifiant du compte',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: SelectableText(user.uid)),
                        IconButton(
                          tooltip: 'Copier l’identifiant',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: user.uid),
                            );
                            if (context.mounted) {
                              showSnack(context, 'Identifiant copié.');
                            }
                          },
                          icon: const Icon(Icons.copy_outlined),
                        ),
                      ],
                    ),
                    if (user.role == UserRole.student)
                      InfoRow(
                        label: 'Solde disponible',
                        value: '${user.solde} FCFA',
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Nom affiché',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _nameController,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nom complet',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                onChanged: (_) => setState(() {
                  _dirty = true;
                  _success = null;
                }),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return 'Entrez votre nom complet';
                  if (name.length > 80) return '80 caractères maximum';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'Enregistrer le nom',
              icon: Icons.save_outlined,
              loading: _saving,
              onPressed: _dirty ? () => _save(user) : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              MessageCard(
                icon: Icons.error_outline,
                color: AppColors.error,
                message: _error!,
              ),
            ],
            if (_success != null) ...[
              const SizedBox(height: 12),
              MessageCard(
                icon: Icons.check_circle_outline,
                color: AppColors.success,
                message: _success!,
              ),
            ],
            const SizedBox(height: 16),
            if (user.role == UserRole.student)
              ToolTile(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Historique des recharges',
                subtitle: 'Consulter les crédits ajoutés à votre compte',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RechargeHistoryScreen(),
                  ),
                ),
              ),
            ToolTile(
              icon: Icons.lock_reset_outlined,
              title: 'Mot de passe',
              subtitle: 'Recevoir un lien pour choisir un nouveau mot de passe',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ForgotPasswordScreen(
                    authService: _auth,
                    initialEmail: user.email,
                    returnLabel: 'Retour au profil',
                  ),
                ),
              ),
            ),
            ToolTile(
              icon: Icons.info_outline,
              title: 'À propos d’ABINCI',
              subtitle: 'Version ${AppMetadata.version}',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'ABINCI',
                applicationVersion: AppMetadata.version,
                applicationIcon: const AbinciBrand(size: 48),
                children: const [
                  Text('Application du restaurant universitaire de l’EMIG.'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _saving ? null : widget.onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
              ),
            ),
          ],
        );
      },
    ),
  );
}
