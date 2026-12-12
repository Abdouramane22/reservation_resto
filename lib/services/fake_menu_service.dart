import '../models/menu_model.dart';
import 'menu_service.dart';

class FakeMenuService implements MenuService {
  @override
  Stream<List<MenuModel>> menusDuJour() {
    final today = DateTime.now();
    return Stream.value([
      MenuModel(
        id: 'm1',
        date: today,
        service: 'midi',
        nomPlat: 'Riz sauce arachide',
        description: 'Riz blanc, sauce arachide et poulet',
        prix: 500,
        stockRestant: 25,
      ),
      MenuModel(
        id: 'm2',
        date: today,
        service: 'midi',
        nomPlat: 'Spaghetti bolognaise',
        description: 'Spaghetti, sauce à la viande hachée',
        prix: 600,
        stockRestant: 0,
      ),
      MenuModel(
        id: 'm3',
        date: today,
        service: 'soir',
        nomPlat: 'Couscous au poisson',
        description: 'Couscous, légumes et poisson',
        prix: 500,
        stockRestant: 12,
      ),
    ]);
  }
}
