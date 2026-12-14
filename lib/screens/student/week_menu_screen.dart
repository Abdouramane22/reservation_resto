import 'package:flutter/material.dart';

import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/menu_model.dart';
import '../../services/menu_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/menu_tile.dart';
import 'meal_selection_screen.dart';

/// Menu du restaurant : aujourd'hui + 6 jours (maquette 5).
class WeekMenuScreen extends StatefulWidget {
  final MenuService menuService;
  const WeekMenuScreen({super.key, required this.menuService});

  @override
  State<WeekMenuScreen> createState() => _WeekMenuScreenState();
}

class _WeekMenuScreenState extends State<WeekMenuScreen> {
  late final Stream<List<MenuModel>> _stream = widget.menuService
      .menusSemaine();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AbinciAppBarTitle(suffix: 'Menus')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            'Menus de la semaine',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          StreamBody<List<MenuModel>>(
            stream: _stream,
            emptyIcon: Icons.restaurant_menu,
            emptyMessage: 'Aucun menu publié pour les prochains jours.',
            builder: (context, menus) {
              final days = <String, List<MenuModel>>{};
              for (final m in menus) {
                days.putIfAbsent(m.dateKey, () => []).add(m);
              }
              final today = todayKey();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in days.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Text(
                        entry.key == today
                            ? "Aujourd'hui · ${formatDateFr(parseDateKey(entry.key))}"
                            : formatDateFr(parseDateKey(entry.key)),
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    for (final menu in entry.value)
                      MenuTile(
                        menu: menu,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MealSelectionScreen(menu: menu),
                          ),
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
