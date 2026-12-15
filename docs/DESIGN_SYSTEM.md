# Design system ABINCI

## Identité

Le logo produit est versionné dans `assets/branding/abinci-logo.png`. Le fichier source reçu à la racine
du dépôt est conservé séparément ; les écrans consomment l'asset versionné déclaré dans `pubspec.yaml`.
Les icônes Android utilisent le même fichier source aux densités mipmap existantes.

## Palette et composants

La palette est centralisée dans `lib/core/theme/app_theme.dart` : indigo profond pour l'identité principale,
violet pour les actions, fond légèrement teinté, surfaces blanches, traits discrets, texte sombre et texte
secondaire. Les couleurs de succès, avertissement et erreur sont distinctes de la couleur de marque.

Le thème commun définit les cartes, champs, boutons, AppBars, navigation basse, dialogues, séparateurs,
indicateurs de progression et SnackBars. Les écrans réutilisent `AbinciBrand`, `AbinciAppBarTitle`,
`PrimaryButton`, `MessageCard`, `StreamBody`, `StatusPill`, `MenuTile` et `InfoRow` au lieu de recréer ces
motifs à chaque page.

## Règles d'usage

- Utiliser `formatFcfa` pour afficher les montants entiers en FCFA.
- Garder les erreurs en couleur d'erreur et les avertissements en couleur d'avertissement ; le violet reste
  réservé aux actions et à l'identité.
- Pour un flux de service, distinguer explicitement chargement, erreur, liste vide et données.
- Ne pas afficher de profil, notification ou opération fictive pour remplir un écran. Une fonction absente
  doit être implémentée avec ses services avant d'être présentée comme disponible.
- Préserver des zones tactiles d'au moins 44 px et permettre le défilement des formulaires sur petit écran.
