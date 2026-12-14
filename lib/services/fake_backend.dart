import 'dart:async';

import '../core/utils/date_keys.dart';
import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../models/recharge_model.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';

/// Valeur observable qui rejoue sa valeur courante à chaque nouvel abonné.
class LiveValue<T> {
  LiveValue(this._value);

  T _value;
  final StreamController<T> _controller = StreamController<T>.broadcast();

  T get value => _value;

  set value(T v) {
    _value = v;
    _controller.add(v);
  }

  Stream<T> get stream => Stream<T>.multi((c) {
    c.add(_value);
    final sub = _controller.stream.listen(c.add, onError: c.addError);
    c.onCancel = sub.cancel;
  });
}

/// État en mémoire partagé par les services fake : permet de développer et de
/// démontrer toute l'interface sans Firebase (`--dart-define=USE_FAKES=true`).
class FakeBackend {
  FakeBackend({
    DateTime Function()? clock,
    this.latency = const Duration(milliseconds: 400),
  }) : clock = clock ?? DateTime.now {
    _seed();
  }

  final DateTime Function() clock;

  /// Délai simulé pour tester les états de chargement.
  final Duration latency;

  final Map<String, String> passwords = {};
  final LiveValue<List<UserModel>> users = LiveValue<List<UserModel>>([]);
  final LiveValue<UserModel?> session = LiveValue<UserModel?>(null);
  final LiveValue<List<MenuModel>> menus = LiveValue<List<MenuModel>>([]);
  final LiveValue<List<OrderModel>> orders = LiveValue<List<OrderModel>>([]);
  final LiveValue<List<TicketModel>> tickets = LiveValue<List<TicketModel>>([]);
  final LiveValue<List<RechargeModel>> recharges =
      LiveValue<List<RechargeModel>>([]);

  Future<void> wait() => latency == Duration.zero
      ? Future<void>.value()
      : Future<void>.delayed(latency);

  UserModel? userByEmail(String email) {
    final e = email.trim().toLowerCase();
    for (final u in users.value) {
      if (u.email.toLowerCase() == e) return u;
    }
    return null;
  }

  UserModel? userById(String uid) {
    for (final u in users.value) {
      if (u.uid == uid) return u;
    }
    return null;
  }

  void saveUser(UserModel user) {
    final list = [...users.value];
    final i = list.indexWhere((u) => u.uid == user.uid);
    if (i >= 0) {
      list[i] = user;
    } else {
      list.add(user);
    }
    users.value = list;
    if (session.value?.uid == user.uid) session.value = user;
  }

  void _seed() {
    const accounts = [
      UserModel(
        uid: '1',
        nom: 'Étudiant Test',
        email: 'etudiant@test.com',
        role: UserRole.student,
        solde: 5000,
      ),
      UserModel(
        uid: '2',
        nom: 'Gérant Test',
        email: 'gerant@test.com',
        role: UserRole.manager,
      ),
      UserModel(
        uid: '3',
        nom: 'Agent Test',
        email: 'agent@test.com',
        role: UserRole.agent,
      ),
      UserModel(
        uid: '4',
        nom: 'Aïssa Moussa',
        email: 'etudiant2@test.com',
        role: UserRole.student,
        solde: 300,
      ),
    ];
    for (final a in accounts) {
      passwords[a.email] = '123456';
    }
    users.value = accounts;

    final today = dayOnly(clock());
    final seeded = <MenuModel>[
      MenuModel(
        id: 'm1',
        date: today,
        service: MealService.midi,
        nomPlat: 'Riz sauce arachide',
        description: 'Riz blanc, sauce arachide et poulet',
        prix: 500,
        stockRestant: 25,
        stockInitial: 40,
      ),
      MenuModel(
        id: 'm2',
        date: today,
        service: MealService.midi,
        nomPlat: 'Spaghetti bolognaise',
        description: 'Spaghetti, sauce à la viande hachée',
        prix: 600,
        stockRestant: 0,
        stockInitial: 30,
      ),
      MenuModel(
        id: 'm3',
        date: today,
        service: MealService.soir,
        nomPlat: 'Couscous au poisson',
        description: 'Couscous, légumes et poisson',
        prix: 500,
        stockRestant: 12,
        stockInitial: 30,
      ),
    ];
    for (var i = 1; i <= 3; i++) {
      final d = addDays(today, i);
      seeded.add(
        MenuModel(
          id: '${dateKeyOf(d)}_midi',
          date: d,
          service: MealService.midi,
          nomPlat: i.isEven ? 'Pâtes au poulet' : 'Riz gras',
          description: 'Plat du jour',
          prix: 500,
          stockRestant: 40,
        ),
      );
      seeded.add(
        MenuModel(
          id: '${dateKeyOf(d)}_soir',
          date: d,
          service: MealService.soir,
          nomPlat: i.isEven ? 'Haricots et plantain' : 'Tchep au poisson',
          description: 'Plat du soir',
          prix: 500,
          stockRestant: 30,
        ),
      );
    }
    menus.value = seeded;
  }
}
