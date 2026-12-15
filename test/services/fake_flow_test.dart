import 'package:abinci/core/errors/app_exception.dart';
import 'package:abinci/models/order_model.dart';
import 'package:abinci/models/results.dart';
import 'package:abinci/models/ticket_model.dart';
import 'package:abinci/models/user_model.dart';
import 'package:abinci/services/fake_auth_service.dart';
import 'package:abinci/services/fake_backend.dart';
import 'package:abinci/services/fake_menu_service.dart';
import 'package:abinci/services/fake_order_service.dart';
import 'package:abinci/services/fake_stats_service.dart';
import 'package:abinci/services/fake_ticket_service.dart';
import 'package:abinci/services/fake_wallet_service.dart';
import 'package:flutter_test/flutter_test.dart';

late FakeBackend backend;
late FakeAuthService auth;
late FakeMenuService menus;
late FakeWalletService wallet;
late FakeOrderService orders;
late FakeTicketService tickets;
late FakeStatsService stats;

final _fixedNow = DateTime(2026, 12, 14, 11, 30);

void _setup() {
  backend = FakeBackend(latency: Duration.zero, clock: () => _fixedNow);
  auth = FakeAuthService(backend: backend);
  menus = FakeMenuService(backend: backend);
  wallet = FakeWalletService(backend: backend);
  orders = FakeOrderService(backend: backend);
  tickets = FakeTicketService(backend: backend);
  stats = FakeStatsService(backend: backend);
}

Matcher _code(AppErrorCode c) =>
    isA<AppException>().having((e) => e.code, 'code', c);

void main() {
  setUp(_setup);

  group('Authentification', () {
    test('connexion correcte et mauvais mot de passe', () async {
      final u = await auth.connecter('etudiant@test.com', '123456');
      expect(u.role, UserRole.student);
      expect(auth.utilisateurCourant?.uid, '1');
      await auth.deconnecter();
      expect(auth.utilisateurCourant, isNull);
      await expectLater(
        auth.connecter('etudiant@test.com', 'faux'),
        throwsA(_code(AppErrorCode.invalidCredentials)),
      );
    });

    test('le profil peut modifier uniquement son nom affiché', () async {
      await auth.connecter('etudiant@test.com', '123456');
      await auth.modifierNom('  Aïssa Amadou  ');
      expect(auth.utilisateurCourant?.nom, 'Aïssa Amadou');
      await expectLater(
        auth.modifierNom('   '),
        throwsA(_code(AppErrorCode.invalidInput)),
      );
      await expectLater(
        auth.modifierNom('x' * 81),
        throwsA(_code(AppErrorCode.invalidInput)),
      );
      await auth.deconnecter();
      await expectLater(
        auth.modifierNom('Nom'),
        throwsA(_code(AppErrorCode.unauthenticated)),
      );
    });

    test(
      'l\'inscription crée toujours un étudiant avec un solde nul',
      () async {
        final u = await auth.inscrire(
          'Nouvel Étudiant',
          'Nouveau@Test.com',
          'secret1',
        );
        expect(u.role, UserRole.student);
        expect(u.solde, 0);
        expect(u.email, 'nouveau@test.com');
        await expectLater(
          auth.inscrire('Autre', 'nouveau@test.com', 'secret1'),
          throwsA(_code(AppErrorCode.emailAlreadyUsed)),
        );
        await expectLater(
          auth.inscrire('Faible', 'faible@test.com', '123'),
          throwsA(_code(AppErrorCode.weakPassword)),
        );
      },
    );

    test(
      'le flux de session émet la valeur courante puis les changements',
      () async {
        final events = <String?>[];
        final sub = auth.utilisateurStream.listen((u) => events.add(u?.uid));
        await Future<void>.delayed(Duration.zero);
        await auth.connecter('gerant@test.com', '123456');
        await auth.deconnecter();
        await Future<void>.delayed(Duration.zero);
        await sub.cancel();
        expect(events, [null, '2', null]);
      },
    );
  });

  group('Commande', () {
    test(
      'débite le solde, décrémente le stock, crée commande et ticket',
      () async {
        await auth.connecter('etudiant@test.com', '123456');
        final r = await orders.commander('m1');
        expect(r.nouveauSolde, 4500);
        expect(auth.utilisateurCourant!.solde, 4500);
        expect(
          backend.menus.value.firstWhere((m) => m.id == 'm1').stockRestant,
          24,
        );
        expect(r.order.statut, OrderStatus.commandee);
        expect(r.order.id, '1_m1');
        expect(r.order.ticketId, r.ticket.id);
        expect(
          r.ticket.id == r.order.id,
          isFalse,
        ); // qrToken distinct de l'id de commande
        expect(r.ticket.statut, TicketStatus.active);
        expect(TicketModel.tokenFromPayload(r.ticket.qrPayload), r.ticket.id);
      },
    );

    test(
      'double commande du même menu : refusée, aucun second débit',
      () async {
        await auth.connecter('etudiant@test.com', '123456');
        await orders.commander('m1');
        await expectLater(
          orders.commander('m1'),
          throwsA(_code(AppErrorCode.alreadyOrdered)),
        );
        expect(auth.utilisateurCourant!.solde, 4500);
        expect(
          backend.menus.value.firstWhere((m) => m.id == 'm1').stockRestant,
          24,
        );
        expect(backend.orders.value, hasLength(1));
      },
    );

    test('double soumission simultanée : un seul débit', () async {
      await auth.connecter('etudiant@test.com', '123456');
      final results = await Future.wait([
        orders
            .commander('m1')
            .then<Object>((r) => r)
            .catchError((Object e) => e),
        orders
            .commander('m1')
            .then<Object>((r) => r)
            .catchError((Object e) => e),
      ]);
      expect(results.whereType<OrderReceipt>(), hasLength(1));
      expect(results.whereType<AppException>(), hasLength(1));
      expect(auth.utilisateurCourant!.solde, 4500);
      expect(backend.orders.value, hasLength(1));
    });

    test('solde insuffisant : rien ne change', () async {
      await auth.connecter('etudiant2@test.com', '123456'); // 300 FCFA
      await expectLater(
        orders.commander('m1'),
        throwsA(_code(AppErrorCode.insufficientBalance)),
      );
      expect(auth.utilisateurCourant!.solde, 300);
      expect(
        backend.menus.value.firstWhere((m) => m.id == 'm1').stockRestant,
        25,
      );
      expect(backend.tickets.value, isEmpty);
    });

    test('stock épuisé', () async {
      await auth.connecter('etudiant@test.com', '123456');
      await expectLater(
        orders.commander('m2'),
        throwsA(_code(AppErrorCode.outOfStock)),
      );
    });

    test('menu inexistant et rôle interdit', () async {
      await auth.connecter('etudiant@test.com', '123456');
      await expectLater(
        orders.commander('nope'),
        throwsA(_code(AppErrorCode.menuUnavailable)),
      );
      await auth.connecter('gerant@test.com', '123456');
      await expectLater(
        orders.commander('m1'),
        throwsA(_code(AppErrorCode.permissionDenied)),
      );
    });

    test('le dernier repas ne peut être acheté qu\'une fois', () async {
      backend.menus.value = [
        for (final m in backend.menus.value)
          if (m.id == 'm1') m.copyWith(stockRestant: 1) else m,
      ];
      await auth.connecter('etudiant@test.com', '123456');
      await orders.commander('m1');
      await auth.connecter('etudiant2@test.com', '123456');
      backend.saveUser(auth.utilisateurCourant!.copyWith(solde: 5000));
      await expectLater(
        orders.commander('m1'),
        throwsA(_code(AppErrorCode.outOfStock)),
      );
      expect(
        backend.menus.value.firstWhere((m) => m.id == 'm1').stockRestant,
        0,
      );
    });

    test(
      'l\'historique ne contient que les commandes de l\'étudiant connecté',
      () async {
        await auth.connecter('etudiant@test.com', '123456');
        await orders.commander('m1');
        final mine = await orders.historique().first;
        expect(mine, hasLength(1));
        await auth.connecter('etudiant2@test.com', '123456');
        expect(await orders.historique().first, isEmpty);
      },
    );
  });

  group('Recharge', () {
    test(
      'le gérant recharge : solde augmenté et opération enregistrée',
      () async {
        await auth.connecter('gerant@test.com', '123456');
        final r = await wallet.recharger(studentId: '1', montant: 2000);
        expect(r.nouveauSolde, 7000);
        expect(backend.userById('1')!.solde, 7000);
        final hist = await wallet.recharges(studentId: '1').first;
        expect(hist.single.montant, 2000);
        expect(hist.single.managerId, '2');
      },
    );

    test('montants invalides refusés', () async {
      await auth.connecter('gerant@test.com', '123456');
      for (final m in [0, -10, 100001]) {
        await expectLater(
          wallet.recharger(studentId: '1', montant: m),
          throwsA(_code(AppErrorCode.invalidAmount)),
        );
      }
      expect(backend.userById('1')!.solde, 5000);
    });

    test('étudiant et agent ne peuvent pas recharger', () async {
      await auth.connecter('etudiant@test.com', '123456');
      await expectLater(
        wallet.recharger(studentId: '1', montant: 1000),
        throwsA(_code(AppErrorCode.permissionDenied)),
      );
      await auth.connecter('agent@test.com', '123456');
      await expectLater(
        wallet.recharger(studentId: '1', montant: 1000),
        throwsA(_code(AppErrorCode.permissionDenied)),
      );
      expect(backend.userById('1')!.solde, 5000);
      expect(backend.recharges.value, isEmpty);
    });

    test('recherche d\'étudiants insensible à la casse', () async {
      final r = await wallet.etudiants(recherche: 'AÏSSA').first;
      expect(r.map((u) => u.uid).toList(), ['4']);
      expect(
        (await wallet.etudiants().first).every(
          (u) => u.role == UserRole.student,
        ),
        isTrue,
      );
    });
  });

  group('Menus', () {
    test('seul le gérant publie ; doublon date+service refusé', () async {
      final draft = MenuDraft(
        date: DateTime(2026, 12, 20),
        service: 'midi',
        nomPlat: 'Pâte',
        prix: 500,
        stock: 20,
      );
      await auth.connecter('etudiant@test.com', '123456');
      await expectLater(
        menus.publierMenu(draft),
        throwsA(_code(AppErrorCode.permissionDenied)),
      );
      await auth.connecter('gerant@test.com', '123456');
      await menus.publierMenu(draft);
      await expectLater(
        menus.publierMenu(draft),
        throwsA(_code(AppErrorCode.menuAlreadyExists)),
      );
      expect(backend.menus.value.any((m) => m.id == '2026-12-20_midi'), isTrue);
    });

    test(
      'modifier le stock conserve les repas vendus ; supprimer retire le menu',
      () async {
        await auth.connecter('gerant@test.com', '123456');
        await menus.modifierMenu(
          'm1',
          MenuDraft(
            date: DateTime(2026, 12, 14),
            service: 'midi',
            nomPlat: 'Riz sauce arachide',
            prix: 550,
            stock: 50,
          ),
        );
        final m = backend.menus.value.firstWhere((x) => x.id == 'm1');
        expect(m.stockInitial, 50);
        expect(m.stockRestant, 35); // 40 initiaux, 15 vendus
        expect(m.prix, 550);
        await menus.supprimerMenu('m1');
        expect(backend.menus.value.any((x) => x.id == 'm1'), isFalse);
      },
    );

    test(
      'menus du jour : seulement aujourd\'hui, actifs, midi avant soir',
      () async {
        final list = await menus.menusDuJour().first;
        expect(list.map((m) => m.id).toList(), ['m1', 'm2', 'm3']);
        final week = await menus.menusSemaine().first;
        expect(week.length, greaterThan(list.length));
      },
    );
  });

  group('Tickets', () {
    Future<OrderReceipt> orderAsStudent() async {
      await auth.connecter('etudiant@test.com', '123456');
      final r = await orders.commander('m1');
      await auth.connecter('agent@test.com', '123456');
      return r;
    }

    test('validation unique : valide, puis déjà utilisé', () async {
      final r = await orderAsStudent();
      final preview = await tickets.verifier(r.ticket.qrPayload);
      expect(preview.verdict, TicketVerdict.valide);
      final first = await tickets.validerRetrait(r.ticket.qrPayload);
      expect(first.verdict, TicketVerdict.servi);
      expect(first.ticket!.scannePar, '3');
      final second = await tickets.validerRetrait(r.ticket.qrPayload);
      expect(second.verdict, TicketVerdict.dejaUtilise);
      expect(
        (await tickets.verifier(r.ticket.qrPayload)).verdict,
        TicketVerdict.dejaUtilise,
      );
      expect(backend.orders.value.single.statut, OrderStatus.servie);
      expect(backend.tickets.value.single.statut, TicketStatus.used);
    });

    test('deux agents simultanés : un seul retrait', () async {
      final r = await orderAsStudent();
      final out = await Future.wait([
        tickets.validerRetrait(r.ticket.qrPayload),
        tickets.validerRetrait(r.ticket.qrPayload),
      ]);
      final verdicts = out.map((c) => c.verdict).toList()
        ..sort((a, b) => a.index.compareTo(b.index));
      expect(verdicts, [TicketVerdict.servi, TicketVerdict.dejaUtilise]);
    });

    test('QR invalide ou inconnu', () async {
      await auth.connecter('agent@test.com', '123456');
      expect(
        (await tickets.verifier('bonjour')).verdict,
        TicketVerdict.invalide,
      );
      expect(
        (await tickets.verifier(
          'abinci:v1:3f2b8c1e-5a4d-4e7b-9c10-0a1b2c3d4e5f',
        )).verdict,
        TicketVerdict.invalide,
      );
      expect(
        (await tickets.validerRetrait(
          'abinci:v1:3f2b8c1e-5a4d-4e7b-9c10-0a1b2c3d4e5f',
        )).verdict,
        TicketVerdict.invalide,
      );
    });

    test('un étudiant ne peut pas valider un ticket', () async {
      await auth.connecter('etudiant@test.com', '123456');
      final r = await orders.commander('m1');
      await expectLater(
        tickets.validerRetrait(r.ticket.qrPayload),
        throwsA(_code(AppErrorCode.permissionDenied)),
      );
      expect(backend.tickets.value.single.statut, TicketStatus.active);
    });

    test('l\'agent voit ses validations récentes', () async {
      final r = await orderAsStudent();
      await tickets.validerRetrait(r.ticket.qrPayload);
      final recent = await tickets.validationsRecentes().first;
      expect(recent.single.id, r.ticket.id);
    });
  });

  group('Statistiques', () {
    test('cohérentes avec les commandes réelles', () async {
      await auth.connecter('etudiant@test.com', '123456');
      final a = await orders.commander('m1');
      await orders.commander('m3');
      await auth.connecter('agent@test.com', '123456');
      await tickets.validerRetrait(a.ticket.qrPayload);
      final days = await stats.parJour(jours: 3).first;
      expect(days.length, 3);
      final today = days.last;
      expect(today.dateKey, '2026-12-14');
      expect(today.commandes, 2);
      expect(today.servis, 1);
      expect(today.servisMidi, 1);
      expect(today.servisSoir, 0);
      expect(today.enAttente, 1);
      expect(days.first.commandes, 0);
      // repas disponibles = stocks restants des menus actifs du jour (m1:24, m2:0, m3:11)
      expect(await stats.repasDisponibles(DateTime(2026, 12, 14)), 35);
    });
  });
}
