import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/menu_service.dart';
import 'order_history_screen.dart';
import 'student_home_screen.dart';
import 'week_menu_screen.dart';
import '../auth/profile_screen.dart';

/// Espace étudiant : accueil, menus de la semaine, historique des commandes.
class StudentShell extends StatefulWidget {
  final UserModel user;
  final MenuService menuService;
  final VoidCallback onLogout;

  const StudentShell({
    super.key,
    required this.user,
    required this.menuService,
    required this.onLogout,
  });

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          StudentHomeScreen(
            user: widget.user,
            menuService: widget.menuService,
            onLogout: widget.onLogout,
          ),
          WeekMenuScreen(menuService: widget.menuService),
          const OrderHistoryScreen(),
          ProfileScreen(onLogout: widget.onLogout),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Menus',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
