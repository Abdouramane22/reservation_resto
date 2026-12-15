# Tests

## 1. Exécution

### Flutter et Android

Sur ce projet, Flutter/Dart ne sont pas installés sur l'hôte Linux. La validation officielle est exécutée
par `.github/workflows/ci.yml` sur GitHub Actions. Un poste disposant de Flutter compatible peut lancer :

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```

### Firebase Emulator Suite (Node.js 22 et Java 21)

```bash
cd firebase
npm ci
cd ../functions && npm ci && cd ../firebase
npm run check:config
npm run test:rules
npm run test:notifications
```

Ces tests n'utilisent pas de vrai projet Firebase ni de secrets de production. Le CLI télécharge le binaire
Firestore Emulator au premier lancement ; l'accès réseau au dépôt Google est requis.

## 2. Contenu

| Fichier | Portée |
|---|---|
| `test/core/core_test.dart` | erreurs (`AppException`), clés de jour, UUID v4, références, formats |
| `test/core/email_validator_test.dart` | validation des adresses e-mail des formulaires d'authentification |
| `test/models/models_test.dart` | lecture des modèles (montants entiers, compatibilité ancien format, jeton QR, statut inconnu non utilisable) |
| `test/services/business_rules_test.dart` | règles de commande (solde, stock, doublon, menu passé/désactivé), transitions de statut, évaluation d'un ticket (valide / déjà utilisé / annulé / invalide / incohérent), montants de recharge, validation de menu, recalcul du stock |
| `test/services/fake_flow_test.dart` | parcours complets : connexion/inscription, commande (débit + stock + ticket), double commande, double soumission simultanée, solde insuffisant, stock épuisé, recharge, droits par rôle, publication de menus, validation unique d'un ticket, deux agents simultanés, statistiques cohérentes |
| `test/widget/app_flow_test.dart` | écran de connexion (erreur lisible), routage par rôle, déconnexion, restauration de session |
| `test/widget/menu_tile_test.dart` | affichage prix / stock / épuisé / désactivé |
| `firebase/rules-tests/rules.test.mjs` | règles Firestore : profils, rôles, menus, commandes (falsifications de prix, de stock, de débit), recharges, tickets (réutilisation, validation par un étudiant), statistiques, accès par défaut |
| `functions/test/notifications.test.js` | contenu des notifications issu des données métier et déclencheurs testés sur Firestore Emulator |

Les transactions des tests de règles reproduisent celles de l'application : si vous modifiez un service
Firestore, mettez à jour le test correspondant.

## 3. État des vérifications

| Vérification | Résultat |
|---|---|
| Flutter format/analyze/tests/build | Non exécutés : Flutter et Dart absents de cet environnement |
| Node.js / npm | Node v22.23.2 et npm 10.9.8 via NVM ; chemin ajouté uniquement aux commandes, aucun réglage système modifié |
| `npm run check:config` | Réussi localement |
| `npm run test:rules` | Réussi sur Firestore Emulator : 57 tests, 0 échec. L'émulateur a dû être lancé hors du bac à sable car celui-ci interdisait les ports loopback. |
| `npm run test:notifications` | Réussi sur Firestore + Functions Emulator : 3 tests, 0 échec (payloads, commande, recharge). |
| Statut GitHub Actions | Non consulté : jeton `gh` invalide et API GitHub inaccessible depuis cet environnement |
| Services Firebase contre un vrai Firestore / Auth | Non couverts : les tests automatisés utilisent l'émulateur |

## 4. Recette manuelle de bout en bout (émulateur ou projet réel)

Préparer deux appareils / émulateurs (ou se reconnecter alternativement) et lancer `npm run seed` si émulateur.

1. **Étudiant** `etudiant@test.com` : accueil → solde 5 000 FCFA, menus du jour, badge de stock.
2. Menu « Riz sauce arachide » → **Commander** → confirmer → écran « Commande confirmée » → **Voir mon ticket QR**.
   Vérifier : solde 4 500 FCFA, stock −1, ticket « Valide — à retirer », commande dans l'onglet *Mes tickets*.
3. Retenter la même commande : message « Vous avez déjà commandé ce repas ».
4. **Étudiant 2** (solde 300) : commande refusée — « Solde insuffisant ».
5. **Gérant** : *Étudiants et recharges* → rechercher « Aïssa » → recharger 1 000 FCFA → solde 1 300 ; l'opération apparaît dans l'historique.
6. **Gérant** : *Gestion des menus* → créer un menu demain/midi ; modifier son stock ; le désactiver (il disparaît chez l'étudiant) ; le supprimer.
7. **Agent** : *Scanner un ticket* → viser le QR de l'étudiant → « Ticket valide » → **Valider le retrait** → « Retrait validé ».
8. Rescanner le même QR : « Ticket déjà utilisé ». Côté étudiant, le ticket passe à « Repas retiré » en direct.
9. Scanner un QR quelconque (ex. une page web) : « Ticket invalide ».
10. **Gérant** : *Statistiques* → 1 repas servi, commandes cohérentes ; tableau de bord à jour.
11. Couper le Wi-Fi puis commander : message « Pas de connexion… » et aucun débit.
12. **Sécurité** : dans la console / l'émulateur, vérifier qu'un compte étudiant ne peut pas modifier `role` ni `solde` (ces cas sont couverts par `rules.test.mjs`).
