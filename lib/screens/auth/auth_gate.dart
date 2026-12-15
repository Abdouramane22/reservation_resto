import 'package:flutter/material.dart';

import '../../core/errors/app_exception.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/menu_service.dart';
import '../../widgets/common_widgets.dart';
import '../agent/agent_home_screen.dart';
import '../manager/manager_home_screen.dart';
import '../student/student_shell.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

/// Point d'entrée : restaure la session, charge le profil en temps réel et
/// route vers l'espace correspondant au rôle. La déconnexion (ou l'expiration
/// de session) ramène toujours à l'écran de connexion.
class AuthGate extends StatefulWidget {
  final AuthService authService;
  final MenuService menuService;

  const AuthGate({
    super.key,
    required this.authService,
    required this.menuService,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _hadUser = false;

  Future<void> _logout() async {
    try {
      await widget.authService.deconnecter();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, userMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: widget.authService.utilisateurStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final user = snapshot.data;

        if (user == null) {
          if (snapshot.hasError) {
            return _GateError(
              message: userMessage(snapshot.error!),
              onLogout: _logout,
            );
          }
          if (_hadUser) {
            // Déconnexion ou session expirée : on ferme les écrans empilés.
            _hadUser = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            });
          }
          return LoginScreen(
            authService: widget.authService,
            // La navigation est pilotée par le flux de session.
            onLoggedIn: (_) {},
          );
        }

        _hadUser = true;
        switch (user.role) {
          case UserRole.student:
            return StudentShell(
              user: user,
              menuService: widget.menuService,
              onLogout: _logout,
            );
          case UserRole.manager:
            return ManagerHomeScreen(user: user, onLogout: _logout);
          case UserRole.agent:
            return AgentHomeScreen(user: user, onLogout: _logout);
        }
      },
    );
  }
}

class _GateError extends StatelessWidget {
  final String message;
  final VoidCallback onLogout;
  const _GateError({required this.message, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: MessageCard(
            icon: Icons.error_outline,
            message: message,
            action: OutlinedButton(
              onPressed: onLogout,
              child: const Text('Se déconnecter'),
            ),
          ),
        ),
      ),
    );
  }
}
