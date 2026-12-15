# Architecture d'ABINCI

## 1. Vue d'ensemble

```
 Écrans (screens/, widgets/)            ← Abdouramane
        │  context.read<Service>() / StreamBuilder
        ▼
 Interfaces de services (lib/services/*_service.dart)      ← contrat stable
        │
        ├── Implémentations Firestore  (firestore_*.dart, firebase_auth_service.dart)
        │        └── NetworkGuard (réseau + délai) + mapFirebaseError (erreurs lisibles)
        └── Implémentations « fake » en mémoire (fake_*.dart) — mode démo / tests
        │
 Règles métier pures (business_rules.dart) — partagées par Firestore, fakes et tests
 Modèles (lib/models/) — Dart pur, sans dépendance Firebase
```

Les écrans ne contiennent **aucune** requête Firestore ni règle métier. Les services sont créés une
seule fois dans `main()` (`AppServices`) puis exposés par `Provider`.

Choix d'état : **Provider** (suffisant ici, simple à expliquer) ; l'état réactif vient des `Stream`
Firestore (menus, solde, historique, ticket).

## 2. Modèle de données Firestore

| Collection / id | Champs | Écriture |
|---|---|---|
| `users/{uid}` | `nom`, `email`, `emailLower`, `role` (`student`\|`manager`\|`agent`), `solde` (int FCFA), `dateCreation`, `lastOpId` | création : étudiant, solde 0 ; solde : débit de commande ou recharge uniquement ; `role` : jamais depuis le client |
| `menus/{yyyy-MM-dd_service}` | `dateKey`, `service` (`midi`\|`soir`), `nomPlat`, `description`, `prix`, `stockInitial`, `stockRestant`, `actif`, `creePar`, `creeLe`, `lastOrderId` | gérant ; étudiant : stock −1 avec sa commande |
| `commandes/{uid}_{menuId}` | `studentId`, `menuId`, `nomPlat`, `prix`, `service`, `dateService`, `dateCommande`, `statut` (`commandee`\|`servie`\|`annulee`), `ticketId`, `reference`, `servieLe` | étudiant (création) ; agent/gérant (→ `servie`) |
| `tickets/{qrToken}` | `commandeId`, `studentId`, `qrToken`, `statut` (`active`\|`used`\|`cancelled`\|`expired`), copies `nomPlat`/`service`/`dateService`/`reference`, `creeLe`, `usedAt`, `scannePar` | étudiant (création) ; agent/gérant (`active`→`used`) |
| `recharges/{id}` | `studentId`, `studentNom`, `managerId`, `montant`, `date`, `type` | gérant, création seule (journal immuable) |
| `stats/{yyyy-MM-dd}` | `dateKey`, `servis`, `servisMidi`, `servisSoir`, `lastTicketId`, `maj` | agent/gérant, incrément lié à un ticket |
| `users/{uid}/notifications/{id}` | `title`, `body`, `category`, `destinationType`, `destinationId`, `createdAt`, `lu` | Cloud Functions Admin crée depuis commandes/recharges ; propriétaire marque lue |

Décisions :
- **Montants** : entiers FCFA (aucun `double`).
- **Identifiant de commande déterministe `uid_menuId`** : un étudiant ne commande qu'une fois un menu ; une
  double soumission ou une nouvelle tentative ne peut jamais produire un second débit.
- **Identifiant de ticket = `qrToken` (UUID v4)**, distinct de l'identifiant de commande, généré avec un
  générateur aléatoire sûr. Le QR contient `abinci:v1:<uuid>` : aucune donnée personnelle.
- **Débits** : ce sont les commandes ; `recharges` ne contient que les crédits. L'historique financier complet =
  recharges + commandes.
- **Statistiques** : `servis` est un compteur incrémenté dans la transaction de validation ; `commandes` et
  `annulees` sont comptées à la volée sur `commandes` (requêtes d'agrégation) donc toujours cohérentes.
- `lastOpId` / `lastOrderId` sont des marqueurs techniques qui permettent aux règles de relier un changement de
  solde ou de stock à la commande / recharge créée dans la même transaction.

Index composites (`firestore.indexes.json`) : `commandes(studentId, dateCommande↓)`,
`recharges(studentId, date↓)`, `tickets(scannePar, usedAt↓)`.

## 3. Transactions

**Commande** (`FirestoreOrderService.commander`) — une transaction :
lecture profil + menu + commande → contrôles (`OrderRules.validate` : doublon, disponibilité, stock, solde) →
écriture atomique : solde −prix, stock −1, commande, ticket. Si une étape échoue, rien n'est écrit.
Deux étudiants sur le dernier repas : Firestore sérialise les transactions concurrentes ; la seconde relit
`stockRestant = 0` et échoue avec `outOfStock`.

**Recharge** (`FirestoreWalletService.recharger`) — une transaction : lecture étudiant, création de la
recharge et mise à jour du solde ; le solde ne bouge jamais sans l'opération enregistrée.

**Validation d'un ticket** (`FirestoreTicketService.validerRetrait`) — une transaction : lecture ticket +
commande + compteur du jour → `TicketRules.evaluate` → écriture atomique : ticket `used`, commande `servie`,
statistiques +1. Deux agents simultanés : un seul reçoit `servi`, l'autre `dejaUtilise`.

Les transactions exigent le réseau : hors ligne elles sont refusées explicitement (`NetworkGuard`).

## 4. Sécurité

La vérification du rôle dans Flutter n'est **pas** une mesure de sécurité : tout est re-vérifié par
`firestore.rules`, qui n'accepte une écriture que si elle a la forme exacte d'une opération légitime
(`getAfter` / `existsAfter` sur la transaction) :

| Exigence | Mécanisme |
|---|---|
| L'étudiant ne modifie pas son solde | seul un débit égal au prix d'une commande créée dans la même transaction est accepté |
| Pas d'auto-attribution de rôle | création : `role == 'student'`, `solde == 0` ; `role` absent de toute mise à jour permise |
| Promotion gérant / agent | environnement de confiance : console Firebase ou `firebase/tools/set-role.mjs` (SDK Admin) |
| Stock protégé | décrément de 1 uniquement, menu actif et non épuisé, avec commande + débit dans la même transaction |
| Pas de commande sans paiement | la création de commande exige le débit exact et le décrément de stock dans la même transaction |
| Pas de double débit | identifiant `uid_menuId` ; la création n'est possible qu'une fois |
| Ticket à usage unique | `active → used` une seule fois, `scannePar == uid`, `usedAt == request.time`, commande `servie` et compteur liés |
| Agent ne recharge pas | écritures sur `users`/`recharges` réservées au gérant |
| Tickets non énumérables | UUID v4 ; l'agent peut lire un ticket par id mais ne liste que ses propres validations |
| Statistiques cohérentes | un incrément exige un ticket `active` du jour passé à `used` dans la même transaction |

Les règles sont testables avec l'émulateur : `firebase/rules-tests/rules.test.mjs` (57 cas).

Les fonctions `functions/index.js` créent une notification après une vraie commande ou recharge, et lors
du passage d'une commande à un statut suivi. Elles écrivent via le SDK Admin dans le sous-ensemble privé
du compte concerné ; les clients ne peuvent que lire leur propre flux et passer `lu` à `true`. Le déploiement
des notifications nécessite `firebase deploy --only functions`.

## 5. Limites connues (à citer dans le rapport)

1. **Les opérations sensibles s'exécutent côté client** (transactions) : les règles imposent leur *forme*,
   pas toute la logique. Un client modifié peut produire une commande cohérente (même débit, même stock) sans
   passer par l'interface — effet identique à une commande normale — mais ne peut ni créditer son solde, ni
   changer de rôle, ni utiliser deux fois un ticket.
2. Les règles ne connaissent pas « aujourd'hui » : la vérification qu'un menu n'est pas passé est faite côté
   client (`OrderRules.validate`).
3. La conformité des valeurs `reference` et `nomPlat` du ticket est vérifiée par recopie de la commande, pas
   par une logique d'unicité.
4. Un agent de confiance peut consommer un ticket actif sans présenter le QR (il connaît l'identifiant) : les
   agents sont du personnel autorisé.
5. Pas d'App Check ni de limitation de débit (plan Spark, hors périmètre).
6. Si le réseau coupe après le commit mais avant l'acquittement, l'écran voit un `timeout` ; une nouvelle
   tentative de commande est refusée (`alreadyOrdered`) et le ticket se retrouve dans l'historique : **jamais
   de second débit**. Une recharge, elle, peut être refaite par erreur : le gérant doit vérifier l'historique.
7. Fuseau : les jours sont calculés sur l'heure locale du téléphone (Niger, UTC+1).
8. Limite Firestore de 20 accès `get`/`exists` par requête dans les règles : la transaction de commande en
   utilise ≈ 12 ; surveiller si on ajoute des contrôles.
9. Solution de remplacement si le projet devait aller en production : déplacer commande / recharge / validation
   dans des Cloud Functions callable (même contrat de service, `firestore.rules` passées en lecture seule).

## 6. Gestion des erreurs

`AppException(code, message)` — message français affichable (`toString()` = message, donc compatible avec le
code existant `e.toString().replaceFirst('Exception: ', '')`). `mapFirebaseError` traduit les erreurs
Firebase (Auth, Firestore, réseau, délai) ; `NetworkGuard` vérifie la connectivité et impose un délai de 15 s.
Les résultats d'un scan (valide, déjà utilisé, invalide…) sont des valeurs de retour (`TicketCheck`), pas des
exceptions.
