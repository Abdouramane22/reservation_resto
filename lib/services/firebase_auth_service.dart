import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/firestore_paths.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/network_guard.dart';
import '../models/user_model.dart';
import 'auth_service.dart';

/// Authentification Firebase + profil `users/{uid}`.
///
/// - L'inscription crée toujours un profil `student` avec un solde de 0 : les
///   règles Firestore refusent tout autre rôle ou solde à la création.
/// - Les rôles `manager` et `agent` s'attribuent hors de l'application
///   (console Firebase ou script Admin), jamais depuis le client.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance {
    _authSub = _auth.authStateChanges().listen(
      _onAuthChanged,
      onError: (Object e) => _ctrl.addError(mapFirebaseError(e)),
    );
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final StreamController<UserModel?> _ctrl =
      StreamController<UserModel?>.broadcast();
  // ignore: unused_field
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;

  UserModel? _courant;
  bool _resolved = false;
  String? _registeringName;
  final Set<String> _creating = {};

  @override
  UserModel? get utilisateurCourant => _courant;

  @override
  Stream<UserModel?> get utilisateurStream => Stream<UserModel?>.multi((c) {
    if (_resolved) c.add(_courant);
    final sub = _ctrl.stream.listen(c.add, onError: c.addError);
    c.onCancel = sub.cancel;
  });

  void _onAuthChanged(User? user) {
    _profileSub?.cancel();
    _profileSub = null;
    if (user == null) {
      _courant = null;
      _resolved = true;
      _ctrl.add(null);
      return;
    }
    _profileSub = _db
        .collection(FirestorePaths.users)
        .doc(user.uid)
        .snapshots()
        .listen((snap) {
          final data = snap.data();
          if (!snap.exists || data == null) {
            // Cache vide : on attend la réponse du serveur avant de créer.
            if (!snap.metadata.isFromCache) _ensureProfile(user);
            return;
          }
          final model = UserModel.fromMap(user.uid, data);
          _courant = model;
          _resolved = true;
          _ctrl.add(model);
        }, onError: (Object e) => _ctrl.addError(mapFirebaseError(e)));
  }

  Future<void> _ensureProfile(User user) async {
    if (!_creating.add(user.uid)) return;
    try {
      final email = (user.email ?? '').trim();
      final chosen = (_registeringName ?? user.displayName ?? '').trim();
      final nom = chosen.isNotEmpty
          ? chosen
          : (email.contains('@') ? email.split('@').first : 'Étudiant');
      await _db.collection(FirestorePaths.users).doc(user.uid).set({
        'nom': nom,
        'email': email,
        'emailLower': email.toLowerCase(),
        'role': UserRole.student.name,
        'solde': 0,
        'dateCreation': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _ctrl.addError(mapFirebaseError(e));
    } finally {
      _creating.remove(user.uid);
    }
  }

  Future<UserModel> _awaitProfile(String uid) async {
    final known = _courant;
    if (known != null && known.uid == uid) return known;
    try {
      final user = await utilisateurStream
          .firstWhere((u) => u != null && u.uid == uid)
          .timeout(const Duration(seconds: 15));
      return user!;
    } on TimeoutException {
      throw AppException.timeout();
    }
  }

  @override
  Future<UserModel> connecter(String email, String motDePasse) {
    return NetworkGuard.run(() async {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: motDePasse,
      );
      return _awaitProfile(cred.user!.uid);
    }, timeout: const Duration(seconds: 25));
  }

  @override
  Future<UserModel> inscrire(String nom, String email, String motDePasse) {
    return NetworkGuard.run(() async {
      _registeringName = nom.trim();
      try {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: motDePasse,
        );
        try {
          await cred.user!.updateDisplayName(nom.trim());
        } catch (_) {
          /* sans importance : le nom est dans le profil */
        }
        return await _awaitProfile(cred.user!.uid);
      } finally {
        _registeringName = null;
      }
    }, timeout: const Duration(seconds: 25));
  }

  @override
  Future<void> deconnecter() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw mapFirebaseError(e);
    }
  }

  @override
  Future<void> reinitialiserMotDePasse(String email) {
    return NetworkGuard.run(
      () => _auth.sendPasswordResetEmail(email: email.trim()),
    );
  }

  @override
  Future<void> modifierNom(String nom) {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw AppException.unauthenticated();
    final normalized = nom.trim();
    if (normalized.isEmpty || normalized.length > 80) {
      throw AppException.invalidInput(
        'Le nom complet doit contenir entre 1 et 80 caractères.',
      );
    }
    return NetworkGuard.run(() async {
      await _db.collection(FirestorePaths.users).doc(currentUser.uid).update({
        'nom': normalized,
      });
    });
  }
}
