import '../core/errors/app_exception.dart';
import '../core/utils/date_keys.dart';
import '../models/menu_model.dart';
import '../models/results.dart';
import '../models/user_model.dart';
import 'business_rules.dart';
import 'fake_backend.dart';
import 'menu_service.dart';

class FakeMenuService implements MenuService {
  FakeMenuService({FakeBackend? backend}) : backend = backend ?? FakeBackend();

  final FakeBackend backend;

  static int _order(MenuModel a, MenuModel b) {
    final c = a.dateKey.compareTo(b.dateKey);
    if (c != 0) return c;
    final s = a.service.compareTo(b.service); // « midi » < « soir »
    if (s != 0) return s;
    final n = a.nomPlat.compareTo(b.nomPlat);
    return n != 0 ? n : a.id.compareTo(b.id);
  }

  List<MenuModel> _between(
    int fromOffset,
    int toOffset, {
    required bool onlyActive,
  }) {
    final today = dayOnly(backend.clock());
    final from = dateKeyOf(addDays(today, fromOffset));
    final to = dateKeyOf(addDays(today, toOffset));
    return backend.menus.value
        .where(
          (m) => m.dateKey.compareTo(from) >= 0 && m.dateKey.compareTo(to) <= 0,
        )
        .where((m) => !onlyActive || m.actif)
        .toList()
      ..sort(_order);
  }

  @override
  Stream<List<MenuModel>> menusDuJour() =>
      backend.menus.stream.map((_) => _between(0, 0, onlyActive: true));

  @override
  Stream<List<MenuModel>> menusSemaine() =>
      backend.menus.stream.map((_) => _between(0, 6, onlyActive: true));

  @override
  Stream<List<MenuModel>> tousLesMenus() =>
      backend.menus.stream.map((_) => _between(-7, 30, onlyActive: false));

  void _requireManager() {
    if (backend.session.value?.role != UserRole.manager) {
      throw AppException.permissionDenied();
    }
  }

  @override
  Future<void> publierMenu(MenuDraft draft) async {
    _requireManager();
    MenuRules.validateDraft(draft);
    await backend.wait();
    final key = dateKeyOf(draft.date);
    final exists = backend.menus.value.any(
      (m) => m.dateKey == key && m.service == draft.service,
    );
    if (exists) throw AppException.menuAlreadyExists();
    backend.menus.value = [
      ...backend.menus.value,
      MenuModel(
        id: MenuRules.menuId(key, draft.service),
        date: dayOnly(draft.date),
        service: draft.service,
        nomPlat: draft.nomPlat.trim(),
        description: draft.description.trim(),
        prix: draft.prix,
        stockRestant: draft.stock,
        stockInitial: draft.stock,
        actif: draft.actif,
      ),
    ];
  }

  @override
  Future<void> modifierMenu(String menuId, MenuDraft draft) async {
    _requireManager();
    MenuRules.validateDraft(draft);
    await backend.wait();
    final list = [...backend.menus.value];
    final i = list.indexWhere((m) => m.id == menuId);
    if (i < 0) throw AppException.notFound('Menu');
    final old = list[i];
    list[i] = MenuModel(
      id: old.id,
      date: old.date,
      service: old.service,
      nomPlat: draft.nomPlat.trim(),
      description: draft.description.trim(),
      prix: draft.prix,
      stockRestant: MenuRules.stockAfterEdit(
        oldInitial: old.stockInitial,
        oldRestant: old.stockRestant,
        newInitial: draft.stock,
      ),
      stockInitial: draft.stock,
      actif: draft.actif,
    );
    backend.menus.value = list;
  }

  @override
  Future<void> supprimerMenu(String menuId) async {
    _requireManager();
    await backend.wait();
    backend.menus.value = backend.menus.value
        .where((m) => m.id != menuId)
        .toList();
  }
}
