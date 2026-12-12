import 'package:flutter/material.dart';

import 'screens/auth/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/fake_auth_service.dart';
import 'services/fake_menu_service.dart';
import 'services/menu_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService authService = FakeAuthService();
    final MenuService menuService = FakeMenuService();

    return MaterialApp(
      title: 'ABINCI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A4B8C),
          surface: const Color(0xFFFCF9F4),
          error: const Color(0xFFC6283D),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFCF9F4),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFCF9F4),
          foregroundColor: Color(0xFF252B35),
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD0D7E2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD0D7E2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF1A4B8C), width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFD0D7E2)),
          ),
        ),
        useMaterial3: true,
      ),
      home: AuthGate(authService: authService, menuService: menuService),
    );
  }
}
