import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app_exception.dart';

/// Transforme toute erreur technique en [AppException] compréhensible.
AppException mapFirebaseError(Object error) {
  if (error is AppException) return error;

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return AppException.invalidCredentials();
      case 'invalid-email':
        return AppException.invalidEmail();
      case 'email-already-in-use':
        return AppException.emailAlreadyUsed();
      case 'weak-password':
        return AppException.weakPassword();
      case 'user-disabled':
        return AppException.userDisabled();
      case 'too-many-requests':
        return AppException.tooManyRequests();
      case 'network-request-failed':
        return AppException.network(error);
    }
    return AppException.unknown(error);
  }

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return AppException.permissionDenied(error);
      case 'unavailable':
        return AppException.network(error);
      case 'deadline-exceeded':
        return AppException.timeout(error);
      case 'not-found':
        return AppException.notFound();
      case 'unauthenticated':
        return AppException.unauthenticated();
    }
    return AppException.unknown(error);
  }

  if (error is TimeoutException) return AppException.timeout(error);
  if (error is SocketException) return AppException.network(error);
  return AppException.unknown(error);
}

/// Convertit les erreurs d'un flux en [AppException].
Stream<T> mapStreamErrors<T>(Stream<T> source) => source.transform(
  StreamTransformer<T, T>.fromHandlers(
    handleError: (Object e, StackTrace st, EventSink<T> sink) =>
        sink.addError(mapFirebaseError(e), st),
  ),
);
