import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/menu_model.dart';
import '../../models/results.dart';
import '../../services/menu_service.dart';
import '../../widgets/common_widgets.dart';

/// Création / modification d'un menu. Retourne `true` si enregistré.
class MenuFormScreen extends StatefulWidget {
  final MenuModel? menu;
  const MenuFormScreen({super.key, this.menu});

  @override
  State<MenuFormScreen> createState() => _MenuFormScreenState();
}

class _MenuFormScreenState extends State<MenuFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nom = TextEditingController(
    text: widget.menu?.nomPlat ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.menu?.description ?? '',
  );
  late final TextEditingController _prix = TextEditingController(
    text: widget.menu?.prix.toString() ?? '',
  );
  late final TextEditingController _stock = TextEditingController(
    text: widget.menu?.stockInitial.toString() ?? '',
  );
  late DateTime _date = widget.menu?.date ?? dayOnly(DateTime.now());
  late String _service = widget.menu?.service ?? MealService.midi;
  late bool _actif = widget.menu?.actif ?? true;
  bool _loading = false;
  String? _error;

  bool get _editing => widget.menu != null;

  @override
  void dispose() {
    _nom.dispose();
    _description.dispose();
    _prix.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = dayOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: addDays(today, 90),
    );
    if (picked != null) setState(() => _date = dayOnly(picked));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final menus = context.read<MenuService>();
    final navigator = Navigator.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    final draft = MenuDraft(
      date: _date,
      service: _service,
      nomPlat: _nom.text.trim(),
      description: _description.text.trim(),
      prix: int.parse(_prix.text.trim()),
      stock: int.parse(_stock.text.trim()),
      actif: _actif,
    );
    try {
      if (_editing) {
        await menus.modifierMenu(widget.menu!.id, draft);
      } else {
        await menus.publierMenu(draft);
      }
      if (!mounted) return;
      navigator.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = userMessage(e);
        _loading = false;
      });
    }
  }

  String? _validateInt(
    String? v, {
    required int min,
    required int max,
    required String label,
  }) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return '$label : entrez un nombre entier';
    if (n < min || n > max) return '$label : entre $min et $max';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Modifier le menu' : 'Nouveau menu'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nom,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Plat'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Entrez le nom du plat'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (facultatif)',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _prix,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Prix (FCFA)',
                        ),
                        validator: (v) =>
                            _validateInt(v, min: 1, max: 100000, label: 'Prix'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stock,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Stock initial',
                        ),
                        validator: (v) =>
                            _validateInt(v, min: 0, max: 9999, label: 'Stock'),
                      ),
                    ),
                  ],
                ),
                if (_editing)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Stock restant actuel : ${widget.menu!.stockRestant}. Les repas déjà vendus restent déduits.',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                const SizedBox(height: 18),
                Text(
                  'Date et service',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _editing ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(formatDateFr(_date)),
                ),
                const SizedBox(height: 10),
                IgnorePointer(
                  ignoring: _editing,
                  child: Opacity(
                    opacity: _editing ? 0.5 : 1,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment<String>(
                          value: MealService.midi,
                          label: Text('Midi'),
                          icon: Icon(Icons.wb_sunny_outlined),
                        ),
                        ButtonSegment<String>(
                          value: MealService.soir,
                          label: Text('Soir'),
                          icon: Icon(Icons.nights_stay_outlined),
                        ),
                      ],
                      selected: {_service},
                      onSelectionChanged: (s) =>
                          setState(() => _service = s.first),
                    ),
                  ),
                ),
                if (_editing)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'La date et le service ne peuvent pas être modifiés : supprimez et recréez le menu si nécessaire.',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Menu visible par les étudiants'),
                  value: _actif,
                  onChanged: (v) => setState(() => _actif = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  MessageCard(
                    icon: Icons.error_outline,
                    color: AppColors.accent,
                    message: _error!,
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: _editing ? 'Enregistrer' : 'Publier le menu',
                  loading: _loading,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
