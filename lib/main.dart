import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/auth_gate.dart';
import 'services/app_services.dart';
import 'services/auth_service.dart';
import 'services/menu_service.dart';
import 'services/notification_service.dart';
import 'services/order_service.dart';
import 'services/stats_service.dart';
import 'services/ticket_service.dart';
import 'services/wallet_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mode démo : services en mémoire, aucune dépendance à Firebase.
  if (AppConfig.useFakes) {
    runApp(AbinciApp(services: AppServices.fake()));
    return;
  }

  if (!AppConfig.firebaseConfigured) {
    runApp(const ConfigurationErrorApp());
    return;
  }

  try {
    await Firebase.initializeApp(options: AppConfig.firebaseOptions);
    if (AppConfig.useEmulator) {
      FirebaseFirestore.instance.useFirestoreEmulator(
        AppConfig.emulatorHost,
        8080,
      );
      await FirebaseAuth.instance.useAuthEmulator(AppConfig.emulatorHost, 9099);
    }
  } catch (e) {
    runApp(ConfigurationErrorApp(details: e.toString()));
    return;
  }

  runApp(AbinciApp(services: AppServices.firebase()));
}

/// Les services sont créés une seule fois (dans `main`) puis exposés par Provider.
class AbinciApp extends StatelessWidget {
  final AppServices services;
  const AbinciApp({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>.value(value: services.auth),
        Provider<MenuService>.value(value: services.menu),
        Provider<WalletService>.value(value: services.wallet),
        Provider<OrderService>.value(value: services.order),
        Provider<TicketService>.value(value: services.ticket),
        Provider<StatsService>.value(value: services.stats),
        Provider<NotificationService>.value(value: services.notification),
      ],
      child: MaterialApp(
        title: 'ABINCI',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: services.demo
            ? (context, child) => Banner(
                message: 'DÉMO',
                location: BannerLocation.bottomStart,
                child: child ?? const SizedBox.shrink(),
              )
            : null,
        home: AuthGate(authService: services.auth, menuService: services.menu),
      ),
    );
  }
}

/// Affiché quand ni Firebase ni le mode démo ne sont configurés.
class ConfigurationErrorApp extends StatelessWidget {
  final String? details;
  const ConfigurationErrorApp({super.key, this.details});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ListView(
              children: [
                const Icon(
                  Icons.settings_suggest_outlined,
                  size: 40,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Configuration Firebase manquante',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Renseignez les identifiants Firebase (firebase/env.json, voir docs/FIREBASE_SETUP.md) puis lancez :\n\n'
                  'flutter run --dart-define-from-file=firebase/env.json\n\n'
                  'Pour essayer l’application sans Firebase (données de démonstration) :\n\n'
                  'flutter run --dart-define=USE_FAKES=true',
                ),
                if (details != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Détail technique : $details',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
