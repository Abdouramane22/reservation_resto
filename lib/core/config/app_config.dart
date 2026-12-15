import 'package:firebase_core/firebase_core.dart';

/// Configuration d'exécution, injectée avec `--dart-define` /
/// `--dart-define-from-file=firebase/env.json` (aucun secret dans le dépôt).
abstract final class AppConfig {
  /// `true` : services en mémoire (démo, développement de l'interface).
  static const bool useFakes = bool.fromEnvironment('USE_FAKES');

  /// `true` : Firebase Emulator Suite (Auth 9099, Firestore 8080).
  static const bool useEmulator = bool.fromEnvironment('USE_EMULATOR');

  /// 10.0.2.2 = machine hôte vue depuis l'émulateur Android.
  static const String emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );

  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const String _senderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );

  /// En mode émulateur, un projet « demo-abinci » suffit.
  static bool get firebaseConfigured =>
      useEmulator ||
      (_apiKey.isNotEmpty &&
          _appId.isNotEmpty &&
          _projectId.isNotEmpty &&
          _senderId.isNotEmpty);

  static FirebaseOptions get firebaseOptions => FirebaseOptions(
    apiKey: _apiKey.isEmpty ? 'demo-api-key' : _apiKey,
    appId: _appId.isEmpty ? '1:000000000000:android:0000000000000000' : _appId,
    messagingSenderId: _senderId.isEmpty ? '000000000000' : _senderId,
    projectId: _projectId.isEmpty ? 'demo-abinci' : _projectId,
  );
}
