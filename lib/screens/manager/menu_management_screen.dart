import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/menu_model.dart';
import '../../models/results.dart';
import '../../services/menu_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/menu_tile.dart';
import 'menu_form_screen.dart';

/// Gestion des menus (maquette 12) : liste, activation, modification, suppression.
class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  late final MenuService _menus = context.read<MenuService>();
  late final Stream<List<MenuModel>> _stream = _menus.tousLesMenus();
  final Set<String> _busy = {};

  MenuDraft _draftOf(MenuModel m, {bool? actif}) => MenuDraft(
    date: m.date,
    service: m.service,
    nomPlat: m.nomPlat,
    description: m.description,
    prix: m.prix,
    stock: m.stockInitial,
    actif: actif ?? m.actif,
  );

  Future<void> _toggle(MenuModel m, bool actif) async {
    if (_busy.contains(m.id)) return;
    setState(() => _busy.add(m.id));
    try {
      await _menus.modifierMenu(m.id, _draftOf(m, actif: actif));
      if (mounted) {
        showSnack(context, actif ? 'Menu activé.' : 'Menu désactivé.');
      }
    } catch (e) {
      if (mounted) showSnack(context, userMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(m.id));
    }
  }

  Future<void> _delete(MenuModel m) async {
    final ok = await confirmDialog(
      context,
      title: 'Supprimer ce menu ?',
      message:
          '« ${m.nomPlat} » (${serviceLabel(m.service)}, ${formatDateFr(m.date)}) sera supprimé. Les commandes déjà passées restent valides.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await _menus.supprimerMenu(m.id);
      if (mounted) showSnack(context, 'Menu supprimé.');
    } catch (e) {
      if (mounted) showSnack(context, userMessage(e), error: true);
    }
  }

  Future<void> _openForm([MenuModel? menu]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => MenuFormScreen(menu: menu)),
    );
    if (saved == true && mounted) {
      showSnack(context, menu == null ? 'Menu publié.' : 'Menu mis à jour.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des menus')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau menu'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        children: [
          StreamBody<List<MenuModel>>(
            stream: _stream,
            emptyIcon: Icons.restaurant_menu,
            emptyMessage: 'Aucun menu. Créez le premier avec « Nouveau menu ».',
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
                    for (final m in entry.value)
                      MenuTile(
                        menu: m,
                        onTap: () => _openForm(m),
                        trailing: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: m.actif,
                              onChanged: _busy.contains(m.id)
                                  ? null
                                  : (v) => _toggle(m, v),
                            ),
                            Text(
                              '${m.stockRestant}/${m.stockInitial}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            IconButton(
                              tooltip: 'Supprimer',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(m),
                            ),
                          ],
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
