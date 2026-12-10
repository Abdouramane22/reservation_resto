import '../models/user_model.dart';
import 'auth_service.dart';

class FakeAuthService implements AuthService {
  UserModel? _courant;

  // Comptes fictifs (aucune donnée réelle)
  final _comptes = <String, UserModel>{
    'etudiant@test.com': const UserModel(
      uid: '1',
      nom: 'Étudiant Test',
      email: 'etudiant@test.com',
      role: UserRole.student,
      solde: 5000,
    ),
    'gerant@test.com': const UserModel(
      uid: '2',
      nom: 'Gérant Test',
      email: 'gerant@test.com',
      role: UserRole.manager,
    ),
    'agent@test.com': const UserModel(
      uid: '3',
      nom: 'Agent Test',
      email: 'agent@test.com',
      role: UserRole.agent,
    ),
  };

  @override
  UserModel? get utilisateurCourant => _courant;

  @override
  Future<UserModel> connecter(String email, String motDePasse) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final user = _comptes[email.trim().toLowerCase()];
    if (user == null || motDePasse != '123456') {
      throw Exception('Email ou mot de passe incorrect');
    }
    _courant = user;
    return user;
  }

  @override
  Future<UserModel> inscrire(
    String nom,
    String email,
    String motDePasse,
  ) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final user = UserModel(
      uid: DateTime.now().millisecondsSinceEpoch.toString(),
      nom: nom,
      email: email,
      role: UserRole.student,
    );
    _comptes[email.toLowerCase()] = user;
    _courant = user;
    return user;
  }

  @override
  Future<void> deconnecter() async => _courant = null;
}
