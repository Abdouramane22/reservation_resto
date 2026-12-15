import 'package:abinci/core/errors/app_exception.dart';
import 'package:abinci/models/menu_model.dart';
import 'package:abinci/models/order_model.dart';
import 'package:abinci/models/results.dart';
import 'package:abinci/models/ticket_model.dart';
import 'package:abinci/services/business_rules.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 14, 10);

MenuModel _menu({
  int prix = 500,
  int stock = 10,
  bool actif = true,
  DateTime? date,
}) => MenuModel(
  id: 'm',
  date: date ?? DateTime(2026, 12, 14),
  service: 'midi',
  nomPlat: 'Riz',
  prix: prix,
  stockRestant: stock,
  actif: actif,
);

void _expectCode(void Function() f, AppErrorCode code) {
  expect(f, throwsA(isA<AppException>().having((e) => e.code, 'code', code)));
}

TicketModel _ticket([TicketStatus s = TicketStatus.active]) => TicketModel(
  id: 't1',
  commandeId: 'c1',
  studentId: 's1',
  statut: s,
  nomPlat: 'Riz',
  service: 'midi',
  dateService: '2026-12-14',
  reference: 'AB-1',
);

OrderModel _order({
  String statut = OrderStatus.commandee,
  String ticketId = 't1',
  String studentId = 's1',
}) => OrderModel(
  id: 'c1',
  studentId: studentId,
  menuId: 'm',
  nomPlat: 'Riz',
  prix: 500,
  service: 'midi',
  dateService: '2026-12-14',
  dateCommande: _now,
  statut: statut,
  ticketId: ticketId,
  reference: 'AB-1',
);

void main() {
  group('OrderRules.validate', () {
    test('commande valide : ne lève rien, solde exact accepté', () {
      OrderRules.validate(
        menu: _menu(),
        solde: 500,
        alreadyOrdered: false,
        now: _now,
      );
    });
    test(
      'solde insuffisant',
      () => _expectCode(
        () => OrderRules.validate(
          menu: _menu(),
          solde: 499,
          alreadyOrdered: false,
          now: _now,
        ),
        AppErrorCode.insufficientBalance,
      ),
    );
    test(
      'stock épuisé',
      () => _expectCode(
        () => OrderRules.validate(
          menu: _menu(stock: 0),
          solde: 9999,
          alreadyOrdered: false,
          now: _now,
        ),
        AppErrorCode.outOfStock,
      ),
    );
    test(
      'menu désactivé',
      () => _expectCode(
        () => OrderRules.validate(
          menu: _menu(actif: false),
          solde: 9999,
          alreadyOrdered: false,
          now: _now,
        ),
        AppErrorCode.menuUnavailable,
      ),
    );
    test(
      'menu d\'un jour passé',
      () => _expectCode(
        () => OrderRules.validate(
          menu: _menu(date: DateTime(2026, 12, 13)),
          solde: 9999,
          alreadyOrdered: false,
          now: _now,
        ),
        AppErrorCode.menuUnavailable,
      ),
    );
    test('menu du lendemain commandable', () {
      OrderRules.validate(
        menu: _menu(date: DateTime(2026, 12, 15)),
        solde: 600,
        alreadyOrdered: false,
        now: _now,
      );
    });
    test(
      'double commande refusée en premier',
      () => _expectCode(
        () => OrderRules.validate(
          menu: _menu(stock: 0),
          solde: 0,
          alreadyOrdered: true,
          now: _now,
        ),
        AppErrorCode.alreadyOrdered,
      ),
    );
    test('calcul du nouveau solde et identifiant déterministe', () {
      expect(OrderRules.newBalance(5000, 500), 4500);
      expect(OrderRules.orderId('uid', 'menu'), 'uid_menu');
    });
    test('transitions de statut de commande', () {
      expect(
        OrderRules.canTransition(OrderStatus.commandee, OrderStatus.servie),
        isTrue,
      );
      expect(
        OrderRules.canTransition(OrderStatus.servie, OrderStatus.commandee),
        isFalse,
      );
      expect(
        OrderRules.canTransition(OrderStatus.servie, OrderStatus.servie),
        isFalse,
      );
    });
  });

  group('TicketRules.evaluate', () {
    test('ticket actif + commande à retirer => valide', () {
      expect(
        TicketRules.evaluate(ticket: _ticket(), order: _order()).verdict,
        TicketVerdict.valide,
      );
    });
    test('ticket absent => invalide', () {
      expect(TicketRules.evaluate().verdict, TicketVerdict.invalide);
    });
    test('commande absente => invalide', () {
      final c = TicketRules.evaluate(ticket: _ticket());
      expect(c.verdict, TicketVerdict.invalide);
      expect(c.message, contains('Commande introuvable'));
    });
    test('ticket utilisé => déjà utilisé', () {
      expect(
        TicketRules.evaluate(
          ticket: _ticket(TicketStatus.used),
          order: _order(statut: OrderStatus.servie),
        ).verdict,
        TicketVerdict.dejaUtilise,
      );
    });
    test('commande servie même si le ticket est resté actif => déjà utilisé (défense en profondeur)', () {
      expect(
        TicketRules.evaluate(
          ticket: _ticket(),
          order: _order(statut: OrderStatus.servie),
        ).verdict,
        TicketVerdict.dejaUtilise,
      );
    });
    test('ticket annulé', () {
      expect(
        TicketRules.evaluate(
          ticket: _ticket(TicketStatus.cancelled),
          order: _order(),
        ).verdict,
        TicketVerdict.annule,
      );
    });
    test('ticket expiré => invalide avec message dédié', () {
      final c = TicketRules.evaluate(
        ticket: _ticket(TicketStatus.expired),
        order: _order(),
      );
      expect(c.verdict, TicketVerdict.invalide);
      expect(c.message, 'Ticket expiré.');
    });
    test('incohérence ticket/commande => invalide', () {
      expect(
        TicketRules.evaluate(
          ticket: _ticket(),
          order: _order(ticketId: 'autre'),
        ).verdict,
        TicketVerdict.invalide,
      );
      expect(
        TicketRules.evaluate(
          ticket: _ticket(),
          order: _order(studentId: 'autre'),
        ).verdict,
        TicketVerdict.invalide,
      );
    });
    test(
      'transitions de ticket : un ticket utilisé ne revient jamais à actif',
      () {
        expect(
          TicketRules.canTransition(TicketStatus.active, TicketStatus.used),
          isTrue,
        );
        expect(
          TicketRules.canTransition(TicketStatus.used, TicketStatus.active),
          isFalse,
        );
        expect(
          TicketRules.canTransition(TicketStatus.used, TicketStatus.used),
          isFalse,
        );
      },
    );
  });

  group('WalletRules', () {
    test('montants valides et invalides', () {
      WalletRules.validateAmount(1);
      WalletRules.validateAmount(100000);
      for (final bad in [0, -500, 100001]) {
        _expectCode(
          () => WalletRules.validateAmount(bad),
          AppErrorCode.invalidAmount,
        );
      }
    });
  });

  group('MenuRules', () {
    MenuDraft draft({
      String nom = 'Riz',
      int prix = 500,
      int stock = 10,
      String service = 'midi',
    }) => MenuDraft(
      date: DateTime(2026, 12, 14),
      service: service,
      nomPlat: nom,
      prix: prix,
      stock: stock,
    );

    test('brouillon valide', () => MenuRules.validateDraft(draft()));
    test(
      'nom vide',
      () => _expectCode(
        () => MenuRules.validateDraft(draft(nom: '  ')),
        AppErrorCode.invalidInput,
      ),
    );
    test(
      'prix nul',
      () => _expectCode(
        () => MenuRules.validateDraft(draft(prix: 0)),
        AppErrorCode.invalidInput,
      ),
    );
    test(
      'stock négatif',
      () => _expectCode(
        () => MenuRules.validateDraft(draft(stock: -1)),
        AppErrorCode.invalidInput,
      ),
    );
    test(
      'service inconnu',
      () => _expectCode(
        () => MenuRules.validateDraft(draft(service: 'nuit')),
        AppErrorCode.invalidInput,
      ),
    );

    test('stockAfterEdit conserve les repas déjà vendus', () {
      // 40 initiaux, 25 restants (15 vendus) → nouveau stock initial 50 => 35 restants
      expect(
        MenuRules.stockAfterEdit(
          oldInitial: 40,
          oldRestant: 25,
          newInitial: 50,
        ),
        35,
      );
      // réduction sous le nombre de vendus => 0, jamais négatif
      expect(
        MenuRules.stockAfterEdit(
          oldInitial: 40,
          oldRestant: 25,
          newInitial: 10,
        ),
        0,
      );
      expect(
        MenuRules.stockAfterEdit(
          oldInitial: 40,
          oldRestant: 25,
          newInitial: 20,
        ),
        5,
      );
    });
    test(
      'identifiant de menu',
      () => expect(MenuRules.menuId('2026-12-14', 'soir'), '2026-12-14_soir'),
    );
  });
}
