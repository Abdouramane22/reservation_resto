import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../errors/app_exception.dart';
import '../errors/firebase_error_mapper.dart';

/// Enveloppe des opérations sensibles : vérifie le réseau, applique un
/// délai maximal et convertit les erreurs en [AppException].
///
/// Une transaction Firestore ne peut pas aboutir hors ligne : on refuse donc
/// explicitement plutôt que de laisser l'écran tourner indéfiniment.
abstract final class NetworkGuard {
  static Future<T> run<T>(
    Future<T> Function() action, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      final status = await Connectivity().checkConnectivity();
      if (status.isNotEmpty &&
          status.every((s) => s == ConnectivityResult.none)) {
        throw AppException.network();
      }
    } on AppException {
      rethrow;
    } catch (_) {
      // Impossible de connaître l'état du réseau : on laisse Firebase trancher.
    }

    try {
      return await action().timeout(timeout);
    } on TimeoutException catch (e) {
      throw AppException.timeout(e);
    } catch (e) {
      throw mapFirebaseError(e);
    }
  }
}
