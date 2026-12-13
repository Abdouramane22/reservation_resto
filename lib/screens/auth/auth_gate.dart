import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/menu_service.dart';
import '../agent/agent_home_screen.dart';
import '../manager/manager_home_screen.dart';
import '../student/student_home_screen.dart';
import 'login_screen.dart';
import '../../services/order_service.dart';

class AuthGate extends StatefulWidget {
  final AuthService authService;
  final MenuService menuService;
  final OrderService orderService;
  const AuthGate({
    super.key,
    required this.authService,
    required this.menuService,
    required this.orderService,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  UserModel? _user;

  Future<void> _logout() async {
    await widget.authService.deconnecter();
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return LoginScreen(
        authService: widget.authService,
        onLoggedIn: (u) => setState(() => _user = u),
      );
    }

    switch (user.role) {
      case UserRole.student:
        return StudentHomeScreen(
          user: user,
          menuService: widget.menuService,
          orderService: widget.orderService,
          onLogout: _logout,
        );
      case UserRole.manager:
        return ManagerHomeScreen(
          user: user,
          menuService: widget.menuService,
          onLogout: _logout,
        );
      case UserRole.agent:
        return AgentHomeScreen(
          user: user,
          orderService: widget.orderService,
          onLogout: _logout,
        );
    }
  }
}
