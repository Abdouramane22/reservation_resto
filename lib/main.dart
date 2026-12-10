import 'package:flutter/material.dart';

import 'screens/auth/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/fake_auth_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Un seul endroit pour choisir l'implémentation.
    // Plus tard : FirebaseAuthService()
    final AuthService authService = FakeAuthService();

    return MaterialApp(
      title: 'Resto Ticket',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: AuthGate(authService: authService),
    );
  }
}
