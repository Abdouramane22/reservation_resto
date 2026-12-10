import '../models/user_model.dart';

abstract class AuthService {
  Future<UserModel> connecter(String email, String motDePasse);
  Future<UserModel> inscrire(String nom, String email, String motDePasse);
  Future<void> deconnecter();
  UserModel? get utilisateurCourant;
}
