/// Retourne un message de validation ou `null` quand l'adresse est plausible.
String? validateEmail(String? input) {
  final value = input?.trim() ?? '';
  if (value.isEmpty) return 'Entrez votre adresse e-mail';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
    return 'Adresse e-mail invalide';
  }
  return null;
}
