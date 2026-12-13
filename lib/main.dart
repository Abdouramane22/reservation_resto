import 'package:flutter/material.dart';

import 'screens/auth/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/fake_auth_service.dart';
import 'services/fake_menu_service.dart';
import 'services/fake_order_service.dart';
import 'services/menu_service.dart';
import 'services/order_service.dart';

void main() {
  // Un seul endroit pour choisir les implémentations.
  // Plus tard : FirebaseAuthService(), FirestoreMenuService(), ...
  final fakeMenu = FakeMenuService();
  final AuthService authService = FakeAuthService();
  final MenuService menuService = fakeMenu;
  final OrderService orderService = FakeOrderService(fakeMenu);

  runApp(
    MyApp(
      authService: authService,
      menuService: menuService,
      orderService: orderService,
    ),
  );
}

class MyApp extends StatelessWidget {
  final AuthService authService;
  final MenuService menuService;
  final OrderService orderService;

  const MyApp({
    super.key,
    required this.authService,
    required this.menuService,
    required this.orderService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Resto Ticket',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF177B61),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            side: BorderSide(color: Color(0xFFE1E7E3)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD8E0DB)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD8E0DB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF177B61), width: 1.5),
          ),
        ),
      ),
      home: AuthGate(
        authService: authService,
        menuService: menuService,
        orderService: orderService,
      ),
    );
  }
}
