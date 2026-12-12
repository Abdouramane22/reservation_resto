import 'dart:async';

import '../models/menu_model.dart';
import 'menu_service.dart';

class FakeMenuService implements MenuService {
  final List<MenuModel> _menus;
  final _controller = StreamController<List<MenuModel>>.broadcast();

  FakeMenuService()
    : _menus = [
        MenuModel(
          id: 'm1',
          date: DateTime.now(),
          service: 'midi',
          nomPlat: 'Riz sauce arachide',
          description: 'Riz blanc, sauce arachide et poulet',
          prix: 500,
          stockRestant: 25,
        ),
        MenuModel(
          id: 'm2',
          date: DateTime.now(),
          service: 'midi',
          nomPlat: 'Spaghetti bolognaise',
          description: 'Spaghetti, sauce à la viande hachée',
          prix: 600,
          stockRestant: 0,
        ),
        MenuModel(
          id: 'm3',
          date: DateTime.now(),
          service: 'soir',
          nomPlat: 'Couscous au poisson',
          description: 'Couscous, légumes et poisson',
          prix: 500,
          stockRestant: 3,
        ),
      ];

  @override
  Stream<List<MenuModel>> menusDuJour() async* {
    yield List.of(_menus);
    yield* _controller.stream;
  }

  // Réservé au faux OrderService (le vrai Firestore n'a pas besoin de ça)
  MenuModel? parId(String id) {
    for (final m in _menus) {
      if (m.id == id) return m;
    }
    return null;
  }

  void decrementerStock(String id) {
    final i = _menus.indexWhere((m) => m.id == id);
    if (i == -1) return;
    final m = _menus[i];
    _menus[i] = MenuModel(
      id: m.id,
      date: m.date,
      service: m.service,
      nomPlat: m.nomPlat,
      description: m.description,
      prix: m.prix,
      stockRestant: m.stockRestant - 1,
    );
    _controller.add(List.of(_menus));
  }

  @override
  void publier(MenuModel menu) {
    _menus.add(menu);
    _controller.add(List.of(_menus));
  }

  @override
  void modifier(MenuModel menu) {
    final index = _menus.indexWhere((item) => item.id == menu.id);
    if (index == -1) return;
    _menus[index] = menu;
    _controller.add(List.of(_menus));
  }

  @override
  void supprimer(String menuId) {
    _menus.removeWhere((menu) => menu.id == menuId);
    _controller.add(List.of(_menus));
  }
}
