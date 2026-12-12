import 'package:flutter/material.dart';

import '../../models/menu_model.dart';
import '../../models/user_model.dart';
import '../../services/menu_service.dart';

class ManagerHomeScreen extends StatefulWidget {
  final UserModel user;
  final MenuService menuService;
  final VoidCallback onLogout;

  const ManagerHomeScreen({
    super.key,
    required this.user,
    required this.menuService,
    required this.onLogout,
  });

  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  int _index = 0;
  final _rechargeStudent = TextEditingController();
  final _rechargeAmount = TextEditingController();
  final List<Map<String, String>> _recharges = [];

  @override
  void dispose() {
    _rechargeStudent.dispose();
    _rechargeAmount.dispose();
    super.dispose();
  }

  Future<void> _editMenu({MenuModel? menu}) async {
    final name = TextEditingController(text: menu?.nomPlat);
    final description = TextEditingController(text: menu?.description);
    final price = TextEditingController(
      text: menu == null ? '' : menu.prix.toStringAsFixed(0),
    );
    final stock = TextEditingController(
      text: menu == null ? '' : menu.stockRestant.toString(),
    );
    var service = menu?.service ?? 'midi';
    var date = menu?.date ?? DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(menu == null ? 'Ajouter un menu' : 'Modifier le menu'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nom du plat',
                    prefixIcon: Icon(Icons.restaurant),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: price,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prix FCFA',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: stock,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: service,
                  items: const [
                    DropdownMenuItem(value: 'midi', child: Text('Midi')),
                    DropdownMenuItem(value: 'soir', child: Text('Soir')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => service = value ?? 'midi'),
                  decoration: const InputDecoration(labelText: 'Service'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 7),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null) {
                      setDialogState(() => date = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text('${date.day}/${date.month}/${date.year}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) {
      name.dispose();
      description.dispose();
      price.dispose();
      stock.dispose();
      return;
    }

    final priceValue = double.tryParse(price.text) ?? 0;
    final stockValue = int.tryParse(stock.text) ?? 0;
    if (name.text.trim().isEmpty || priceValue <= 0 || stockValue < 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Renseignez un nom, un prix et un stock valides.'),
          ),
        );
      }
      name.dispose();
      description.dispose();
      price.dispose();
      stock.dispose();
      return;
    }

    final updated = MenuModel(
      id: menu?.id ?? 'menu-${DateTime.now().millisecondsSinceEpoch}',
      date: date,
      service: service,
      nomPlat: name.text.trim(),
      description: description.text.trim(),
      prix: priceValue,
      stockRestant: stockValue,
    );
    if (menu == null) {
      widget.menuService.publier(updated);
    } else {
      widget.menuService.modifier(updated);
    }
    name.dispose();
    description.dispose();
    price.dispose();
    stock.dispose();
  }

  Future<void> _deleteMenu(MenuModel menu) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le menu ?'),
        content: Text('${menu.nomPlat} sera supprimé définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.menuService.supprimer(menu.id);
  }

  void _recharger() {
    final student = _rechargeStudent.text.trim();
    final amount = double.tryParse(_rechargeAmount.text.trim()) ?? 0;
    if (student.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sélectionnez un étudiant et un montant valide.'),
        ),
      );
      return;
    }
    setState(() {
      _recharges.insert(0, {
        'student': student,
        'amount': '${amount.toStringAsFixed(0)} FCFA',
        'date':
            '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
      });
      _rechargeStudent.clear();
      _rechargeAmount.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Tableau de bord', 'Gestion des menus', 'Recharge'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          _Dashboard(onMenus: () => setState(() => _index = 1)),
          _MenusPanel(
            menuService: widget.menuService,
            onAdd: () => _editMenu(),
            onEdit: (menu) => _editMenu(menu: menu),
            onDelete: _deleteMenu,
          ),
          _RechargePanel(
            studentController: _rechargeStudent,
            amountController: _rechargeAmount,
            recharges: _recharges,
            onRecharge: _recharger,
          ),
        ],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => _editMenu(),
              icon: const Icon(Icons.add),
              label: const Text('Nouveau menu'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Menus',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Recharge',
          ),
        ],
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  final VoidCallback onMenus;
  const _Dashboard({required this.onMenus});

  @override
  Widget build(BuildContext context) {
    final cards = [
      ('Repas servis', '42', Icons.restaurant, const Color(0xFF177B61)),
      (
        'Chiffre du jour',
        '21 000 FCFA',
        Icons.payments,
        const Color(0xFF2F80ED),
      ),
      ('Menus actifs', '3', Icons.calendar_today, const Color(0xFFE87935)),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Bonjour Gérant',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map(
                (item) => SizedBox(
                  width: 210,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(item.$3, color: item.$4),
                          const SizedBox(height: 12),
                          Text(
                            item.$2,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(item.$1),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Activité du jour',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                for (final value in [0.25, 0.55, 0.35, 0.8, 0.65])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 10,
                        backgroundColor: const Color(0xFFE9EEEB),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onMenus,
                    icon: const Icon(Icons.restaurant_menu),
                    label: const Text('Gérer les menus'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MenusPanel extends StatelessWidget {
  final MenuService menuService;
  final VoidCallback onAdd;
  final void Function(MenuModel menu) onEdit;
  final void Function(MenuModel menu) onDelete;

  const _MenusPanel({
    required this.menuService,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MenuModel>>(
      stream: menuService.menusDuJour(),
      builder: (context, snapshot) {
        final menus = snapshot.data ?? [];
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (menus.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Aucun menu publié'),
                const SizedBox(height: 8),
                FilledButton(onPressed: onAdd, child: const Text('Ajouter')),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: menus.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final menu = menus[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: const Icon(Icons.restaurant),
                ),
                title: Text(menu.nomPlat),
                subtitle: Text(
                  '${menu.service == 'midi' ? 'Midi' : 'Soir'} · '
                  '${menu.prix.toStringAsFixed(0)} FCFA · '
                  '${menu.stockRestant} disponibles',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit(menu);
                    if (value == 'delete') onDelete(menu);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Modifier')),
                    PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _RechargePanel extends StatelessWidget {
  final TextEditingController studentController;
  final TextEditingController amountController;
  final List<Map<String, String>> recharges;
  final VoidCallback onRecharge;

  const _RechargePanel({
    required this.studentController,
    required this.amountController,
    required this.recharges,
    required this.onRecharge,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Recharger un étudiant',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: studentController,
                  decoration: const InputDecoration(
                    labelText: 'Nom ou email',
                    hintText: 'etudiant@test.com',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant',
                    suffixText: 'FCFA',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRecharge,
                  icon: const Icon(Icons.add_card),
                  label: const Text('Effectuer la recharge'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Dernières recharges',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (recharges.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.history),
              title: Text('Aucune recharge pour le moment'),
            ),
          ),
        for (final recharge in recharges)
          Card(
            child: ListTile(
              leading: const Icon(Icons.check_circle, color: Color(0xFF177B61)),
              title: Text(recharge['student']!),
              subtitle: Text(recharge['date']!),
              trailing: Text(
                '+${recharge['amount']}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}
