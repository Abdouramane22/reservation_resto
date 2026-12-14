import '../models/menu_model.dart';
import '../models/results.dart';

abstract class MenuService {
  /// Menus du jour (midi et soir), mis à jour en temps réel (stock).
  Stream<List<MenuModel>> menusDuJour();

  /// Menus actifs d'aujourd'hui à J+6, triés par date puis service.
  Stream<List<MenuModel>> menusSemaine();

  /// Gérant : tous les menus (y compris inactifs) de J-7 à J+30.
  Stream<List<MenuModel>> tousLesMenus();

  /// Gérant. Lève `menuAlreadyExists` si (date, service) existe déjà.
  Future<void> publierMenu(MenuDraft draft);

  /// Gérant. Date et service ne sont pas modifiables (identifiant dérivé).
  Future<void> modifierMenu(String menuId, MenuDraft draft);

  /// Gérant.
  Future<void> supprimerMenu(String menuId);
}
