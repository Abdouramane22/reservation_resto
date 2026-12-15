import 'package:abinci/core/errors/app_exception.dart';
import 'package:abinci/main.dart';
import 'package:abinci/screens/auth/login_screen.dart';
import 'package:abinci/services/app_services.dart';
import 'package:abinci/services/fake_auth_service.dart';
import 'package:abinci/services/fake_backend.dart';
import 'package:abinci/services/fake_menu_service.dart';
import 'package:abinci/services/fake_order_service.dart';
import 'package:abinci/services/fake_stats_service.dart';
import 'package:abinci/services/fake_ticket_service.dart';
import 'package:abinci/services/fake_wallet_service.dart';
import 'package:abinci/services/fake_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppServices _services(FakeBackend b) => AppServices(
  auth: FakeAuthService(backend: b),
  menu: FakeMenuService(backend: b),
  wallet: FakeWalletService(backend: b),
  order: FakeOrderService(backend: b),
  ticket: FakeTicketService(backend: b),
  stats: FakeStatsService(backend: b),
  notification: FakeNotificationService(),
  demo: false,
);

class _ResetRecordingAuth extends FakeAuthService {
  _ResetRecordingAuth() : super(backend: FakeBackend(latency: Duration.zero));

  String? requestedEmail;
  Object? failure;

  @override
  Future<void> reinitialiserMotDePasse(String email) async {
    requestedEmail = email;
    final error = failure;
    if (error != null) throw error;
  }
}

Future<void> _login(
  WidgetTester tester,
  String email, [
  String password = '123456',
]) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'mot de passe oublié : envoi, confirmation et retour',
    (tester) async {
      final auth = _ResetRecordingAuth();
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(authService: auth, onLoggedIn: (_) {}),
        ),
      );

      await tester.tap(find.text('Mot de passe oublié ?'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'adresse-invalide');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();
      expect(auth.requestedEmail, isNull);
      expect(find.text('Adresse e-mail invalide'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), ' test@example.com ');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();
      expect(auth.requestedEmail, 'test@example.com');
      expect(find.textContaining('Si un compte existe'), findsOneWidget);

      await tester.tap(find.text('Retour à la connexion'));
      await tester.pumpAndSettle();
      expect(find.text('Connexion à votre espace'), findsOneWidget);
    },
  );

  testWidgets(
    'mot de passe oublié : affiche une erreur de service',
    (tester) async {
      final auth = _ResetRecordingAuth()
        ..failure = AppException.tooManyRequests();
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(authService: auth, onLoggedIn: (_) {}),
        ),
      );
      await tester.tap(find.text('Mot de passe oublié ?'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'test@example.com');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();
      expect(
        find.text('Trop de tentatives. Réessayez plus tard.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'LoginScreen : identifiants invalides => message d\'erreur lisible',
    (tester) async {
      final backend = FakeBackend(latency: Duration.zero);
      var loggedIn = false;
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            authService: FakeAuthService(backend: backend),
            onLoggedIn: (_) => loggedIn = true,
          ),
        ),
      );
      await _login(tester, 'etudiant@test.com', 'mauvais-mot-de-passe');
      expect(find.text('Email ou mot de passe incorrect.'), findsOneWidget);
      expect(loggedIn, isFalse);
    },
  );

  testWidgets('LoginScreen : validation du formulaire (email invalide)', (
    tester,
  ) async {
    final backend = FakeBackend(latency: Duration.zero);
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authService: FakeAuthService(backend: backend),
          onLoggedIn: (_) {},
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'pas-un-email');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('routage par rôle : étudiant, gérant, agent', (tester) async {
    final backend = FakeBackend(latency: Duration.zero);
    final services = _services(backend);
    await tester.pumpWidget(AbinciApp(services: services));
    await tester.pumpAndSettle();

    // Étudiant : barre de navigation à 3 onglets.
    await _login(tester, 'etudiant@test.com');
    expect(find.text('Mes tickets'), findsOneWidget);

    // Déconnexion => retour à l'écran de connexion.
    await services.auth.deconnecter();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Se connecter'), findsOneWidget);

    // Gérant : tableau de bord avec les outils de gestion.
    await _login(tester, 'gerant@test.com');
    await tester.scrollUntilVisible(
      find.text('Gestion des menus'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Gestion des menus'), findsOneWidget);
    await services.auth.deconnecter();
    await tester.pumpAndSettle();

    // Agent : accès au scanner.
    await _login(tester, 'agent@test.com');
    expect(find.text('Scanner un ticket'), findsOneWidget);

    // Libère les timers de l'écran gérant avant la fin du test.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'une session existante est restaurée sans repasser par la connexion',
    (tester) async {
      final backend = FakeBackend(latency: Duration.zero);
      final services = _services(backend);
      await services.auth.connecter('agent@test.com', '123456');
      await tester.pumpWidget(AbinciApp(services: services));
      await tester.pumpAndSettle();
      expect(find.text('Scanner un ticket'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Se connecter'), findsNothing);
    },
  );
}
