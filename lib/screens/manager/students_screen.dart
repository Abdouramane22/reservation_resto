import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/user_model.dart';
import '../../services/wallet_service.dart';
import '../../widgets/common_widgets.dart';
import 'recharge_screen.dart';

/// Liste et recherche des étudiants (maquette 13).
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  late final Stream<List<UserModel>> _stream = context
      .read<WalletService>()
      .etudiants();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Étudiants')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Rechercher par nom ou e-mail',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 14),
          StreamBody<List<UserModel>>(
            stream: _stream,
            emptyIcon: Icons.groups_outlined,
            emptyMessage: "Aucun étudiant inscrit pour l'instant.",
            builder: (context, all) {
              final list = all
                  .where(
                    (u) =>
                        _query.isEmpty ||
                        u.nom.toLowerCase().contains(_query) ||
                        u.email.toLowerCase().contains(_query),
                  )
                  .toList();
              if (list.isEmpty) {
                return const MessageCard(
                  icon: Icons.search_off,
                  message: 'Aucun étudiant ne correspond à votre recherche.',
                );
              }
              return Column(
                children: [
                  for (final u in list)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.lightBlue,
                          child: Text(
                            u.nom.isEmpty ? '?' : u.nom[0].toUpperCase(),
                          ),
                        ),
                        title: Text(
                          u.nom,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          u.email,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatFcfa(u.solde),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const Text(
                              'Recharger',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RechargeScreen(student: u),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
