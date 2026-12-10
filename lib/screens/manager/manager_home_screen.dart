import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../widgets/role_home_placeholder.dart';

class ManagerHomeScreen extends StatelessWidget {
  final UserModel user;
  final VoidCallback onLogout;
  const ManagerHomeScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) => RoleHomePlaceholder(
    titre: 'Espace gérant',
    user: user,
    onLogout: onLogout,
  );
}
