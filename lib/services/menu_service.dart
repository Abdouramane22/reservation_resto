import '../models/menu_model.dart';

abstract class MenuService {
  /// Menus du jour (midi et soir), mis à jour en temps réel (stock).
  Stream<List<MenuModel>> menusDuJour();
  void publier(MenuModel menu);
  void modifier(MenuModel menu);
  void supprimer(String menuId);
}
