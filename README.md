# ABINCI — Restaurant universitaire EMIG

Application mobile Android (Flutter + Firebase) de commande de repas et de tickets QR
pour le restaurant universitaire de l'EMIG (Niamey). Projet de Master 2 Génie Logiciel.

> Supprime les tickets papier : l'étudiant consulte les menus, commande à l'avance avec
> son solde virtuel (FCFA) et retire son repas grâce à un ticket QR personnel, validé une
> seule fois par l'agent au comptoir.

| Rôle | Ce qu'il peut faire |
|---|---|
| **Étudiant** | s'inscrire / se connecter, voir les menus (jour, semaine), commander, obtenir un ticket QR, consulter son historique et son solde |
| **Gérant** | créer / modifier / désactiver / supprimer des menus et stocks, rechercher les étudiants, recharger les soldes, consulter l'historique des recharges et les statistiques |
| **Agent** | scanner un ticket QR, le valider (une seule fois), voir ses dernières validations |

Équipe : **Moussa Halido Abdouramane** (interfaces, maquettes Stitch) · **Moussa Ismael** (architecture,
Firebase, sécurité, logique métier, tests).

## Démarrage rapide

Prérequis pour contribuer : Git et Node.js 22. Flutter et Dart ne sont pas requis sur le poste Linux ; les
vérifications Flutter tournent dans GitHub Actions (voir [`docs/CI_CD.md`](docs/CI_CD.md)). Pour lancer
l'application sur un appareil, un environnement Flutter/Android reste nécessaire.

```bash
cd firebase
npm ci
npm run check:config
npm run test:rules
```

Les commandes Flutter ci-dessous sont destinées aux postes équipés de Flutter :

| Mode | Commande | Usage |
|---|---|---|
| **Démo** (aucun Firebase) | `flutter run --dart-define=USE_FAKES=true` | développer / montrer l'interface |
| **Émulateur Firebase** | `cd firebase && npm ci && npm run emulators` puis `flutter run --dart-define=USE_EMULATOR=true` | tester Firebase + règles en local |
| **Firebase réel** | `flutter run --dart-define-from-file=firebase/env.json` | configuration locale (voir `docs/FIREBASE_SETUP.md`) |

Comptes de démonstration (mode démo ou après `npm run seed` sur l'émulateur), mot de passe `123456` :
`etudiant@test.com`, `etudiant2@test.com`, `gerant@test.com`, `agent@test.com`.

Sans option, l'application affiche un écran « Configuration Firebase manquante » qui rappelle ces commandes.

## Structure

```
lib/
  core/        config, erreurs (AppException), thème, utilitaires (dates, ids, réseau)
  models/      User, Menu, Order, Ticket, Recharge, DailyStats, résultats
  services/    interfaces + implémentations Firestore + services « fake » + règles métier pures
  screens/     auth/ student/ manager/ agent/    (interfaces — Abdouramane)
  widgets/     composants partagés
  main.dart    composition : Firebase ou fakes, Provider
firestore.rules · firestore.indexes.json · firebase.json
firebase/      tests des règles (Node + Emulator Suite), scripts (rôles, seed)
test/          tests Dart (modèles, règles métier, flux complets, widgets)
docs/          INTEGRATION_CONTRACTS · ARCHITECTURE · FIREBASE_SETUP · TESTING · DEPLOYMENT
```

## Documentation

- [`docs/INTEGRATION_CONTRACTS.md`](docs/INTEGRATION_CONTRACTS.md) — contrat entre l'interface et la logique métier
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — architecture, modèle de données, transactions, sécurité, limites
- [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) — palette, composants communs et règles d'interface ABINCI
- [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) — connecter l'application à votre projet Firebase
- [`docs/TESTING.md`](docs/TESTING.md) — exécuter les tests, recette manuelle
- [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) — générer l'APK signé
- [`docs/CI_CD.md`](docs/CI_CD.md) — validations et publication GitHub Actions

## État de validation

| Statut | Éléments |
|---|---|
| **Vérifié localement dans cette session** | `npm run check:config`, Emulator Suite : 57 tests Firestore et 3 tests Cloud Functions réussis |
| **Non vérifié dans cette session** | `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, compilation APK et statut GitHub Actions. Flutter/Dart ne sont pas présents et l'accès à l'API GitHub est indisponible. |
| **Fonctions non disponibles** | réservation distincte de la commande, annulation / remboursement (statuts prévus, pas de parcours), expiration des tickets |

> La configuration CI est dans `.github/workflows/ci.yml`. Aucun résultat GitHub Actions n'est présumé sans
> lecture de l'exécution correspondante dans l'onglet **Actions** du dépôt.

Le profil étudiant permet de modifier le nom affiché et consulter les recharges. Le centre de notifications
lit les événements Cloud Functions issus des commandes et recharges réelles ; aucune notification n'est
préremplie en mode démo. Le gérant dispose d'une liste des commandes récentes et de leurs tickets.
Les notifications nécessitent le déploiement des fonctions Firebase (`firebase deploy --only functions`).

## Identité visuelle et authentification

Le logo produit est conservé à sa source, puis embarqué sous `assets/branding/abinci-logo.png`.
Les écrans de démarrage, connexion et inscription ainsi que les icônes Android utilisent cette identité.
La palette indigo/violette est centralisée dans `lib/core/theme/app_theme.dart`.

La récupération du mot de passe est accessible depuis la connexion. Firebase Authentication envoie le lien
avec `sendPasswordResetEmail()` ; l'écran confirme la demande sans révéler si l'adresse correspond à un compte.
Configurez l'expéditeur, le nom du produit, le domaine autorisé et le modèle de réinitialisation dans
**Firebase Console → Authentication → Templates** avant une livraison (voir `docs/FIREBASE_SETUP.md`).
