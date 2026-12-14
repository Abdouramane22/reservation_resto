import 'package:abinci/models/menu_model.dart';
import 'package:abinci/models/order_model.dart';
import 'package:abinci/models/ticket_model.dart';
import 'package:abinci/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserModel', () {
    test('le solde est un entier et le rôle par défaut est student', () {
      final u = UserModel.fromMap('u1', {
        'nom': 'A',
        'email': 'a@b.c',
        'solde': 1500.0,
        'role': 'inconnu',
      });
      expect(u.solde, 1500);
      expect(u.solde is int, isTrue);
      expect(u.role, UserRole.student);
    });

    test('rôles reconnus', () {
      expect(
        UserModel.fromMap('x', {'role': 'manager'}).role,
        UserRole.manager,
      );
      expect(UserModel.fromMap('x', {'role': 'agent'}).role, UserRole.agent);
    });
  });

  group('MenuModel', () {
    test('fromMap lit dateKey, stockInitial et actif', () {
      final m = MenuModel.fromMap('2026-12-14_midi', {
        'dateKey': '2026-12-14',
        'service': 'midi',
        'nomPlat': 'Riz',
        'prix': 500,
        'stockInitial': 40,
        'stockRestant': 12,
        'actif': false,
      });
      expect(m.date, DateTime(2026, 12, 14));
      expect(m.dateKey, '2026-12-14');
      expect(m.stockInitial, 40);
      expect(m.actif, isFalse);
      expect(
        m.disponible,
        isFalse,
      ); // inactif => indisponible même avec du stock
    });

    test('compatibilité : ancien format (date ISO, prix décimal)', () {
      final m = MenuModel.fromMap('m', {
        'date': '2026-12-14T00:00:00.000',
        'prix': 500.0,
        'stockRestant': 3,
      });
      expect(m.prix, 500);
      expect(m.stockInitial, 3);
      expect(m.disponible, isTrue);
    });

    test('stock à zéro => épuisé', () {
      final m = MenuModel(
        id: 'a',
        date: DateTime(2026, 12, 14),
        service: 'soir',
        nomPlat: 'X',
        prix: 100,
        stockRestant: 0,
      );
      expect(m.disponible, isFalse);
    });
  });

  group('OrderModel', () {
    test('serverTimestamp en attente (null) ne casse pas la lecture', () {
      final o = OrderModel.fromMap('u_m', {
        'studentId': 'u',
        'menuId': 'm',
        'dateCommande': null,
        'prix': 500,
        'ticketId': 't',
      });
      expect(o.statut, OrderStatus.commandee);
      expect(o.aRetirer, isTrue);
      expect(o.prix, 500);
    });
  });

  group('TicketModel', () {
    const token = '3f2b8c1e-5a4d-4e7b-9c10-0a1b2c3d4e5f';

    test('qrPayload et lecture du jeton', () {
      final t = TicketModel.fromMap(token, {
        'statut': 'active',
        'commandeId': 'c',
        'studentId': 's',
      });
      expect(t.qrPayload, 'abinci:v1:$token');
      expect(TicketModel.tokenFromPayload(t.qrPayload), token);
      expect(TicketModel.tokenFromPayload('  abinci:v1:$token \n'), token);
    });

    test('payloads invalides refusés', () {
      expect(TicketModel.tokenFromPayload('https://exemple.com'), isNull);
      expect(TicketModel.tokenFromPayload('abinci:v1:pas-un-uuid'), isNull);
      expect(
        TicketModel.tokenFromPayload(token),
        isNull,
      ); // préfixe obligatoire
      expect(TicketModel.tokenFromPayload('abinci:v2:$token'), isNull);
    });

    test('un statut inconnu n\'est jamais utilisable', () {
      final t = TicketModel.fromMap(token, {'statut': 'bizarre'});
      expect(t.statut, TicketStatus.cancelled);
    });
  });
}
