import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../widgets/role_home_placeholder.dart';

class StudentHomeScreen extends StatelessWidget {
  final UserModel user;
  final VoidCallback onLogout;
  const StudentHomeScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) => RoleHomePlaceholder(
    titre: 'Espace étudiant',
    user: user,
    onLogout: onLogout,
  );
}
