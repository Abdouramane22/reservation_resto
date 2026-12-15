/// Codes d'erreur métier et techniques d'ABINCI.
enum AppErrorCode {
  network,
  timeout,
  unauthenticated,
  permissionDenied,
  notFound,
  invalidCredentials,
  emailAlreadyUsed,
  weakPassword,
  invalidEmail,
  userDisabled,
  tooManyRequests,
  menuUnavailable,
  outOfStock,
  insufficientBalance,
  alreadyOrdered,
  invalidAmount,
  invalidInput,
  menuAlreadyExists,
  unknown,
}

/// Erreur affichable à l'utilisateur.
///
/// `toString()` renvoie directement le message français : les écrans qui font
/// `e.toString().replaceFirst('Exception: ', '')` continuent donc de
/// fonctionner sans modification.
class AppException implements Exception {
  final AppErrorCode code;
  final String message;
  final Object? cause;

  const AppException(this.code, this.message, {this.cause});

  factory AppException.network([Object? cause]) => AppException(
    AppErrorCode.network,
    'Pas de connexion. Cette action nécessite internet.',
    cause: cause,
  );
  factory AppException.timeout([Object? cause]) => AppException(
    AppErrorCode.timeout,
    'Le serveur met trop de temps à répondre. Réessayez.',
    cause: cause,
  );
  factory AppException.unauthenticated() => const AppException(
    AppErrorCode.unauthenticated,
    'Session expirée. Reconnectez-vous.',
  );
  factory AppException.permissionDenied([Object? cause]) => AppException(
    AppErrorCode.permissionDenied,
    'Action non autorisée pour votre compte.',
    cause: cause,
  );
  factory AppException.notFound([String what = 'Élément']) =>
      AppException(AppErrorCode.notFound, '$what introuvable.');
  factory AppException.invalidCredentials() => const AppException(
    AppErrorCode.invalidCredentials,
    'Email ou mot de passe incorrect.',
  );
  factory AppException.emailAlreadyUsed() => const AppException(
    AppErrorCode.emailAlreadyUsed,
    'Un compte existe déjà avec cet email.',
  );
  factory AppException.weakPassword() => const AppException(
    AppErrorCode.weakPassword,
    'Mot de passe trop faible (6 caractères minimum).',
  );
  factory AppException.invalidEmail() =>
      const AppException(AppErrorCode.invalidEmail, 'Adresse email invalide.');
  factory AppException.userDisabled() => const AppException(
    AppErrorCode.userDisabled,
    'Ce compte a été désactivé.',
  );
  factory AppException.tooManyRequests() => const AppException(
    AppErrorCode.tooManyRequests,
    'Trop de tentatives. Réessayez plus tard.',
  );
  factory AppException.menuUnavailable() => const AppException(
    AppErrorCode.menuUnavailable,
    "Ce menu n'est plus disponible.",
  );
  factory AppException.outOfStock() =>
      const AppException(AppErrorCode.outOfStock, 'Ce repas est épuisé.');
  factory AppException.insufficientBalance() => const AppException(
    AppErrorCode.insufficientBalance,
    'Solde insuffisant. Rechargez auprès du gérant.',
  );
  factory AppException.alreadyOrdered() => const AppException(
    AppErrorCode.alreadyOrdered,
    'Vous avez déjà commandé ce repas. Retrouvez votre ticket dans l’historique.',
  );
  factory AppException.invalidAmount() =>
      const AppException(AppErrorCode.invalidAmount, 'Montant invalide.');
  factory AppException.invalidInput(String message) =>
      AppException(AppErrorCode.invalidInput, message);
  factory AppException.menuAlreadyExists() => const AppException(
    AppErrorCode.menuAlreadyExists,
    'Un menu existe déjà pour ce jour et ce service.',
  );
  factory AppException.unknown([Object? cause]) => AppException(
    AppErrorCode.unknown,
    'Une erreur est survenue. Réessayez.',
    cause: cause,
  );

  @override
  String toString() => message;
}

/// Message affichable pour n'importe quelle erreur.
String userMessage(Object error) => error is AppException
    ? error.message
    : 'Une erreur est survenue. Réessayez.';
