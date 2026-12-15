enum UserRole { student, manager, agent }

class UserModel {
  final String uid;
  final String nom;
  final String email;
  final UserRole role;

  /// Solde virtuel en FCFA (entier). Lecture seule côté client : il ne change
  /// que par une commande (débit) ou une recharge du gérant.
  final int solde;

  const UserModel({
    required this.uid,
    required this.nom,
    required this.email,
    required this.role,
    this.solde = 0,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      nom: map['nom'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => UserRole.student,
      ),
      solde: (map['solde'] as num?)?.toInt() ?? 0,
    );
  }

  /// Représentation complète (tests, fakes). Les services Firebase n'écrivent
  /// jamais `solde` ni `role` depuis ce map.
  Map<String, dynamic> toMap() => {
    'nom': nom,
    'email': email,
    'role': role.name,
    'solde': solde,
  };

  UserModel copyWith({String? nom, int? solde}) => UserModel(
    uid: uid,
    nom: nom ?? this.nom,
    email: email,
    role: role,
    solde: solde ?? this.solde,
  );
}
