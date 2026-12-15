import '../core/errors/app_exception.dart';
import '../core/utils/ids.dart';
import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../models/results.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import 'business_rules.dart';
import 'fake_backend.dart';
import 'order_service.dart';

class FakeOrderService implements OrderService {
  FakeOrderService({required this.backend});

  final FakeBackend backend;

  @override
  Future<OrderReceipt> commander(String menuId) async {
    final session = backend.session.value;
    if (session == null) throw AppException.unauthenticated();
    if (session.role != UserRole.student) throw AppException.permissionDenied();
    await backend.wait();

    // --- section atomique : aucune attente entre la lecture et l'écriture ---
    final profile = backend.userById(session.uid);
    if (profile == null) throw AppException.unauthenticated();
    MenuModel? menu;
    for (final m in backend.menus.value) {
      if (m.id == menuId) menu = m;
    }
    if (menu == null) throw AppException.menuUnavailable();
    final orderId = OrderRules.orderId(profile.uid, menu.id);
    final already = backend.orders.value.any((o) => o.id == orderId);
    OrderRules.validate(
      menu: menu,
      solde: profile.solde,
      alreadyOrdered: already,
      now: backend.clock(),
    );

    final token = generateUuidV4();
    final reference = generateReference(now: backend.clock());
    final newSolde = OrderRules.newBalance(profile.solde, menu.prix);
    final order = OrderModel(
      id: orderId,
      studentId: profile.uid,
      menuId: menu.id,
      nomPlat: menu.nomPlat,
      prix: menu.prix,
      service: menu.service,
      dateService: menu.dateKey,
      dateCommande: backend.clock(),
      statut: OrderStatus.commandee,
      ticketId: token,
      reference: reference,
    );
    final ticket = TicketModel(
      id: token,
      commandeId: orderId,
      studentId: profile.uid,
      statut: TicketStatus.active,
      nomPlat: menu.nomPlat,
      service: menu.service,
      dateService: menu.dateKey,
      reference: reference,
    );
    backend.saveUser(profile.copyWith(solde: newSolde));
    backend.menus.value = [
      for (final m in backend.menus.value)
        if (m.id == menu.id)
          m.copyWith(stockRestant: m.stockRestant - 1)
        else
          m,
    ];
    backend.orders.value = [order, ...backend.orders.value];
    backend.tickets.value = [ticket, ...backend.tickets.value];
    return OrderReceipt(order: order, ticket: ticket, nouveauSolde: newSolde);
  }

  @override
  Stream<List<OrderModel>> historique() {
    final uid = backend.session.value?.uid;
    return backend.orders.stream.map((all) {
      final list = all.where((o) => o.studentId == uid).toList()
        ..sort((a, b) => b.dateCommande.compareTo(a.dateCommande));
      return list;
    });
  }

  @override
  Stream<List<OrderModel>> commandesGestion({int limite = 100}) {
    if (backend.session.value?.role != UserRole.manager) {
      return Stream<List<OrderModel>>.error(AppException.permissionDenied());
    }
    return backend.orders.stream.map((all) {
      final list = [...all]
        ..sort((a, b) => b.dateCommande.compareTo(a.dateCommande));
      return list.take(limite).toList();
    });
  }

  @override
  Stream<TicketModel?> ticket(String ticketId) =>
      backend.tickets.stream.map((all) {
        for (final t in all) {
          if (t.id == ticketId) return t;
        }
        return null;
      });
}
