import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';
import 'fake_auth_service.dart';
import 'fake_backend.dart';
import 'fake_menu_service.dart';
import 'fake_notification_service.dart';
import 'fake_order_service.dart';
import 'fake_stats_service.dart';
import 'fake_ticket_service.dart';
import 'fake_wallet_service.dart';
import 'firebase_auth_service.dart';
import 'firestore_menu_service.dart';
import 'firestore_notification_service.dart';
import 'firestore_order_service.dart';
import 'firestore_stats_service.dart';
import 'firestore_ticket_service.dart';
import 'firestore_wallet_service.dart';
import 'menu_service.dart';
import 'notification_service.dart';
import 'order_service.dart';
import 'stats_service.dart';
import 'ticket_service.dart';
import 'wallet_service.dart';

/// Conteneur des services, créé une seule fois dans `main()`.
class AppServices {
  final AuthService auth;
  final MenuService menu;
  final WalletService wallet;
  final OrderService order;
  final TicketService ticket;
  final StatsService stats;
  final NotificationService notification;

  /// `true` pour les services en mémoire (affiche un bandeau « DÉMO »).
  final bool demo;

  const AppServices({
    required this.auth,
    required this.menu,
    required this.wallet,
    required this.order,
    required this.ticket,
    required this.stats,
    required this.notification,
    required this.demo,
  });

  /// Services en mémoire (aucune dépendance à Firebase).
  factory AppServices.fake() {
    final backend = FakeBackend();
    return AppServices(
      auth: FakeAuthService(backend: backend),
      menu: FakeMenuService(backend: backend),
      wallet: FakeWalletService(backend: backend),
      order: FakeOrderService(backend: backend),
      ticket: FakeTicketService(backend: backend),
      stats: FakeStatsService(backend: backend),
      notification: FakeNotificationService(),
      demo: true,
    );
  }

  /// Services Firebase (Firebase.initializeApp doit avoir été appelé).
  factory AppServices.firebase() {
    final db = FirebaseFirestore.instance;
    final fbAuth = FirebaseAuth.instance;
    return AppServices(
      auth: FirebaseAuthService(auth: fbAuth, firestore: db),
      menu: FirestoreMenuService(firestore: db, auth: fbAuth),
      wallet: FirestoreWalletService(firestore: db, auth: fbAuth),
      order: FirestoreOrderService(firestore: db, auth: fbAuth),
      ticket: FirestoreTicketService(firestore: db, auth: fbAuth),
      stats: FirestoreStatsService(firestore: db),
      notification: FirestoreNotificationService(firestore: db, auth: fbAuth),
      demo: false,
    );
  }
}
