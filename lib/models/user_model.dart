enum UserRole { student, manager, agent }

class UserModel {
  final String uid;
  final String nom;
  final String email;
  final UserRole role;
  final double solde;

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
      solde: (map['solde'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'nom': nom,
    'email': email,
    'role': role.name,
    'solde': solde,
  };
}
