import 'package:flutter/material.dart';

import '../../models/menu_model.dart';
import '../../models/user_model.dart';
import '../../services/menu_service.dart';
import '../../services/order_service.dart';
import 'history_screen.dart';
import 'ticket_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  final UserModel user;
  final MenuService menuService;
  final OrderService orderService;
  final VoidCallback onLogout;

  const StudentHomeScreen({
    super.key,
    required this.user,
    required this.menuService,
    required this.orderService,
    required this.onLogout,
  });

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  late double _solde = widget.user.solde;
  bool _busy = false;
  List<MenuModel> _menus = [];

  @override
  void initState() {
    super.initState();
    _chargerSolde();
  }

  Future<void> _chargerSolde() async {
    try {
      final s = await widget.orderService.soldeDe(widget.user.uid);
      if (mounted) setState(() => _solde = s);
    } catch (_) {
      // on garde le solde affiché
    }
  }

  Future<void> _commander(MenuModel menu) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la commande'),
        content: Text(
          '${menu.nomPlat} (service du ${menu.service})\n'
          'Prix : ${menu.prix.toStringAsFixed(0)} FCFA',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Commander'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final res = await widget.orderService.commander(
        studentId: widget.user.uid,
        menuId: menu.id,
      );
      if (!mounted) return;
      setState(() => _solde = res.nouveauSolde);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              TicketScreen(commande: res.commande, ticket: res.ticket),
        ),
      );
    } on CommandeException catch (e) {
      _message(e.message);
    } catch (_) {
      _message('Une erreur est survenue. Vérifiez votre connexion.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  void _showWeek(List<MenuModel> menus) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Menu de la semaine',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    for (var day = 0; day < 5; day++)
                      _WeekDayCard(
                        day: DateTime.now().add(Duration(days: day)),
                        menus: menus,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMenuDetail(MenuModel menu) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                menu.nomPlat,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                '${menu.service == 'midi' ? 'Service de midi' : 'Service du soir'} · '
                '${menu.prix.toStringAsFixed(0)} FCFA',
              ),
              if (menu.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(menu.description),
              ],
              const SizedBox(height: 16),
              Text(
                menu.disponible
                    ? '${menu.stockRestant} repas disponibles'
                    : 'Ce menu est épuisé',
                style: TextStyle(
                  color: menu.disponible
                      ? const Color(0xFF177B61)
                      : const Color(0xFFC62828),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: menu.disponible && !_busy
                    ? () {
                        Navigator.pop(context);
                        _commander(menu);
                      }
                    : null,
                child: const Text('Commander'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu du jour'),
        actions: [
          IconButton(
            tooltip: 'Menu de la semaine',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => _showWeek(_menus),
          ),
          IconButton(
            tooltip: 'Mes commandes',
            icon: const Icon(Icons.receipt_long),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => HistoryScreen(
                  studentId: widget.user.uid,
                  orderService: widget.orderService,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: StreamBuilder<List<MenuModel>>(
        stream: widget.menuService.menusDuJour(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Impossible de charger le menu. Réessayez plus tard.',
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final menus = snapshot.data!;
          _menus = menus;
          final midi = menus.where((m) => m.service == 'midi').toList();
          final soir = menus.where((m) => m.service == 'soir').toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SoldeCard(nom: widget.user.nom, solde: _solde),
              const SizedBox(height: 16),
              if (menus.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Center(
                    child: Text("Aucun menu publié pour aujourd'hui"),
                  ),
                ),
              if (midi.isNotEmpty) ...[
                const _SectionTitle('Service de midi'),
                ...midi.map(
                  (m) => _MenuCard(
                    menu: m,
                    busy: _busy,
                    onCommander: () => _commander(m),
                    onDetails: () => _showMenuDetail(m),
                  ),
                ),
              ],
              if (soir.isNotEmpty) ...[
                const _SectionTitle('Service du soir'),
                ...soir.map(
                  (m) => _MenuCard(
                    menu: m,
                    busy: _busy,
                    onCommander: () => _commander(m),
                    onDetails: () => _showMenuDetail(m),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SoldeCard extends StatelessWidget {
  final String nom;
  final double solde;
  const _SoldeCard({required this.nom, required this.solde});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.account_balance_wallet, size: 36),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bonjour $nom'),
                  Text(
                    '${solde.toStringAsFixed(0)} FCFA',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _MenuCard extends StatelessWidget {
  final MenuModel menu;
  final bool busy;
  final VoidCallback onCommander;
  final VoidCallback onDetails;
  const _MenuCard({
    required this.menu,
    required this.busy,
    required this.onCommander,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onDetails,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                menu.nomPlat,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (menu.description.isNotEmpty) Text(menu.description),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${menu.prix.toStringAsFixed(0)} FCFA',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Chip(
                      label: Text(
                        menu.disponible
                            ? '${menu.stockRestant} restants'
                            : 'Épuisé',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (menu.disponible && !busy) ? onCommander : null,
                    child: const Text('Commander'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekDayCard extends StatelessWidget {
  final DateTime day;
  final List<MenuModel> menus;

  const _WeekDayCard({required this.day, required this.menus});

  @override
  Widget build(BuildContext context) {
    final sameDay = menus.where((menu) {
      return menu.date.year == day.year &&
          menu.date.month == day.month &&
          menu.date.day == day.day;
    }).toList();
    const weekdays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final label = '${weekdays[day.weekday - 1]} ${day.day}/${day.month}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (sameDay.isEmpty)
              const Text('Menu à publier')
            else
              for (final menu in sameDay)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${menu.service == 'midi' ? 'Midi' : 'Soir'} · '
                    '${menu.nomPlat} · ${menu.prix.toStringAsFixed(0)} FCFA',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
