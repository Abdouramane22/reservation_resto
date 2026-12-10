import 'package:flutter/material.dart';

import '../models/user_model.dart';

class RoleHomePlaceholder extends StatelessWidget {
  final String titre;
  final UserModel user;
  final VoidCallback onLogout;

  const RoleHomePlaceholder({
    super.key,
    required this.titre,
    required this.user,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titre),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bonjour ${user.nom}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('Rôle : ${user.role.name}'),
          ],
        ),
      ),
    );
  }
}
