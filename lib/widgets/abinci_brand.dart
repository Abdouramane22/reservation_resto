import 'package:flutter/material.dart';

/// Marque fournie par l'équipe produit, utilisée dans les points d'entrée.
class AbinciBrand extends StatelessWidget {
  final double size;

  const AbinciBrand({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/abinci-logo.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: 'Logo ABINCI',
  );
}
