import '../core/errors/app_exception.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'fake_backend.dart';

/// Authentification fictive (mode démo / développement de l'interface).
/// Comptes : etudiant@test.com, gerant@test.com, agent@test.com — mot de passe 123456.
class FakeAuthService implements AuthService {
  FakeAuthService({FakeBackend? backend}) : backend = backend ?? FakeBackend();

  final FakeBackend backend;

  @override
  UserModel? get utilisateurCourant => backend.session.value;

  @override
  Stream<UserModel?> get utilisateurStream => backend.session.stream;

  @override
  Future<UserModel> connecter(String email, String motDePasse) async {
    await backend.wait();
    final user = backend.userByEmail(email);
    if (user == null || backend.passwords[user.email] != motDePasse) {
      throw AppException.invalidCredentials();
    }
    backend.session.value = user;
    return user;
  }

  @override
  Future<UserModel> inscrire(
    String nom,
    String email,
    String motDePasse,
  ) async {
    await backend.wait();
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@')) throw AppException.invalidEmail();
    if (motDePasse.length < 6) throw AppException.weakPassword();
    if (backend.userByEmail(cleanEmail) != null) {
      throw AppException.emailAlreadyUsed();
    }
    final user = UserModel(
      uid: 'u${DateTime.now().microsecondsSinceEpoch}',
      nom: nom.trim(),
      email: cleanEmail,
      role: UserRole.student, // jamais choisi par l'utilisateur
    );
    backend.passwords[cleanEmail] = motDePasse;
    backend.saveUser(user);
    backend.session.value = user;
    return user;
  }

  @override
  Future<void> deconnecter() async {
    backend.session.value = null;
  }

  @override
  Future<void> reinitialiserMotDePasse(String email) async {
    await backend.wait();
    if (!email.contains('@')) throw AppException.invalidEmail();
  }

  @override
  Future<void> modifierNom(String nom) async {
    final user = backend.session.value;
    if (user == null) throw AppException.unauthenticated();
    final normalized = nom.trim();
    if (normalized.isEmpty || normalized.length > 80) {
      throw AppException.invalidInput(
        'Le nom complet doit contenir entre 1 et 80 caractères.',
      );
    }
    await backend.wait();
    backend.saveUser(user.copyWith(nom: normalized));
  }
}
