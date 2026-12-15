import '../models/user_model.dart';

abstract class AuthService {
  Future<UserModel> connecter(String email, String motDePasse);
  Future<UserModel> inscrire(String nom, String email, String motDePasse);
  Future<void> deconnecter();
  UserModel? get utilisateurCourant;

  /// `null` = déconnecté. Réémet à chaque changement du profil (solde inclus).
  /// Ne produit aucun événement tant que la session n'est pas restaurée.
  Stream<UserModel?> get utilisateurStream;

  Future<void> reinitialiserMotDePasse(String email);

  /// Modifie uniquement le nom complet du compte connecté.
  Future<void> modifierNom(String nom);
}
