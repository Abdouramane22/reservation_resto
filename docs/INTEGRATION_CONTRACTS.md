# ABINCI — Contrats d'intégration (UI ⇄ logique métier)

> **Version 1.0 — 13 déc. 2026 (correspond au code livré).** Document de référence commun entre
> **Abdouramane** (interfaces) et **Ismael** (Firebase, services, sécurité).
> Toute modification d'une signature ci-dessous doit être discutée avant d'être
> faite, puis reportée ici dans le même commit.

## 0. Ce qu'Abdouramane doit retenir (résumé)

1. **Les écrans ne parlent jamais à Firebase.** Ils n'utilisent que les
   interfaces de `lib/services/*.dart` et les modèles de `lib/models/*.dart`.
2. **Tu peux développer toutes tes interfaces dès maintenant** avec des
   services *fake* en mémoire (même principe que `FakeAuthService` /
   `FakeMenuService`). Chaque service a son fake : voir §3.
3. **Tes fichiers existants ne changent pas de comportement.** Les seules
   évolutions de modèles (`double` → `int` pour les montants) n'exigent aucune
   modification de tes écrans (`prix.toStringAsFixed(0)` fonctionne aussi sur un `int`).
4. **Solde et stock se rafraîchissent tout seuls** (flux temps réel). Aucun
   « rafraîchir » manuel à coder (§6).
5. **Les erreurs métier arrivent sous forme d'`AppException`** dont le texte est
   déjà en français et directement affichable (§4). Ton pattern actuel
   `e.toString().replaceFirst('Exception: ', '')` continue de fonctionner tel quel.

## 1. Lancer l'application sans Firebase (pour l'UI)

```bash
flutter run --dart-define=USE_FAKES=true
```

`main.dart` choisit alors les services *fake* (état en mémoire partagé : une commande débite vraiment le
solde fake, un scan consomme vraiment le ticket fake…) et affiche un bandeau « DÉMO ». Sans option,
l'application utilise Firebase (`--dart-define-from-file=firebase/env.json`) ou, pour l'émulateur,
`--dart-define=USE_EMULATOR=true` (voir `docs/FIREBASE_SETUP.md`).

Comptes fake : `etudiant@test.com`, `etudiant2@test.com` (300 FCFA), `gerant@test.com`, `agent@test.com`, mot de passe `123456`.

## 2. Injection des services

Les services sont créés **une seule fois** dans `main()` (jamais dans `build()`),
puis exposés par `Provider`. Les écrans existants gardent leurs paramètres de
constructeur (`authService`, `menuService`). Les **nouveaux** écrans récupèrent
leurs services ainsi :

```dart
final orders = context.read<OrderService>();   // dans un callback / initState
final menus  = context.read<MenuService>();
```

Services disponibles : `AuthService`, `MenuService`, `WalletService`,
`OrderService`, `TicketService`, `StatsService`.

## 3. Modèles partagés (`lib/models/`)

Montants : **toujours des `int` en FCFA**. Dates : `DateTime` locales (le
stockage Firestore est géré par les services). Jour d'un service : clé texte
`yyyy-MM-dd` (`dateKey`).

```dart
// --- constantes (lib/models/menu_model.dart) ---
abstract final class MealService {
  static const midi = 'midi';
  static const soir = 'soir';
  static const values = [midi, soir];
}

// --- MenuModel (existant, évolution rétro-compatible) ---
class MenuModel {
  final String id;            // "yyyy-MM-dd_midi" : un seul menu par date et par service
  final DateTime date;
  final String service;       // MealService.midi | MealService.soir
  final String nomPlat;
  final String description;
  final int prix;             // était double
  final int stockRestant;
  final int stockInitial;     // NOUVEAU, optionnel (défaut = stockRestant)
  final bool actif;           // NOUVEAU, optionnel (défaut = true)
  bool get disponible => actif && stockRestant > 0;
  String get dateKey;         // "2026-12-12"
}

// --- UserModel (existant) ---
class UserModel {
  final String uid; final String nom; final String email;
  final UserRole role;        // enum UserRole { student, manager, agent }
  final int solde;            // était double — lecture seule côté client
}

// --- NOUVEAUX ---
abstract final class OrderStatus {
  static const commandee = 'commandee'; static const servie = 'servie'; static const annulee = 'annulee';
}
class OrderModel {
  final String id; final String studentId; final String menuId;
  final String nomPlat; final int prix; final String service;
  final String dateService;   // "yyyy-MM-dd"
  final DateTime dateCommande; final String statut; final String ticketId;
  final String reference;     // ex. "AB-261212-K4X9" (affichage)
  bool get aRetirer => statut == OrderStatus.commandee;
}

enum TicketStatus { active, used, cancelled, expired }
class TicketModel {
  final String id;            // = qrToken (UUID v4, distinct de l'id de commande)
  final String commandeId; final String studentId;
  final TicketStatus statut;
  final String nomPlat; final String service; final String dateService; final String reference;
  final DateTime? usedAt; final String? scannePar;
  bool get used => statut == TicketStatus.used;
  String get qrPayload;       // "abinci:v1:<id>" — c'est CE texte qu'on met dans le QR
}

class RechargeModel {
  final String id; final String studentId; final String studentNom;
  final String managerId; final int montant; final DateTime date;
}

class DailyStats {            // une ligne du graphique / de la liste
  final String dateKey; final int commandes; final int servis; final int annulees;
  final int servisMidi; final int servisSoir;
}

// --- Résultats d'opérations ---
class OrderReceipt { final OrderModel order; final TicketModel ticket; final int nouveauSolde; }
class RechargeResult { final RechargeModel recharge; final int nouveauSolde; }

enum TicketVerdict { valide, servi, dejaUtilise, annule, invalide }
class TicketCheck {
  final TicketVerdict verdict;
  final TicketModel? ticket;  // null si invalide
  final String message;       // français, affichable tel quel
}

class MenuDraft {             // formulaire gérant
  final DateTime date; final String service; final String nomPlat;
  final String description; final int prix; final int stock;   // stock = stock initial
  final bool actif;                                             // défaut true
}
```

## 4. Erreurs (`lib/core/errors/app_exception.dart`)

Toute erreur **technique ou métier bloquante** est levée sous forme d'`AppException` :

```dart
class AppException implements Exception {
  final AppErrorCode code;
  final String message;                  // français, affichable
  @override String toString() => message; // => compatible avec l'existant
}
```

| Code | Message affiché | Levée par |
|---|---|---|
| `network` | « Pas de connexion. Cette action nécessite internet. » | toute action sensible (commande, scan, recharge) |
| `timeout` | « Le serveur met trop de temps à répondre. Réessayez. » | idem |
| `invalidCredentials` | « Email ou mot de passe incorrect. » | `connecter` |
| `emailAlreadyUsed` / `weakPassword` / `invalidEmail` | messages dédiés | `inscrire` |
| `tooManyRequests` | « Trop de tentatives. Réessayez plus tard. » | auth |
| `permissionDenied` | « Action non autorisée pour votre compte. » | toute écriture refusée par les règles |
| `menuUnavailable` | « Ce menu n'est plus disponible. » | `commander` |
| `outOfStock` | « Ce repas est épuisé. » | `commander` |
| `insufficientBalance` | « Solde insuffisant. Rechargez auprès du gérant. » | `commander` |
| `alreadyOrdered` | « Vous avez déjà commandé ce repas. » | `commander` |
| `invalidAmount` | « Montant invalide. » | `recharger` |
| `menuAlreadyExists` | « Un menu existe déjà pour ce jour et ce service. » | `publierMenu` |
| `notFound` | « Élément introuvable. » | divers |
| `unknown` | « Une erreur est survenue. Réessayez. » | tout le reste |

**Résultats d'un scan (ticket invalide, déjà utilisé…) ne sont PAS des
exceptions** : ce sont des valeurs de retour (`TicketCheck`). Seules les pannes
techniques (réseau, permission) lèvent une `AppException`.

Helper à utiliser partout : `String userMessage(Object error)` (dans
`lib/core/errors/app_exception.dart`) — renvoie `message` pour une
`AppException`, sinon le texte générique.

## 5. Interfaces des services (`lib/services/`)

### 5.1 `AuthService` (existant + 2 ajouts)

```dart
abstract class AuthService {
  Future<UserModel> connecter(String email, String motDePasse);
  Future<UserModel> inscrire(String nom, String email, String motDePasse); // toujours rôle student, solde 0
  Future<void> deconnecter();
  UserModel? get utilisateurCourant;
  // NOUVEAU
  Stream<UserModel?> get utilisateurStream;   // null = déconnecté. Réémet à chaque changement du profil (solde inclus)
  Future<void> reinitialiserMotDePasse(String email);
}
```

### 5.2 `MenuService` (existant + ajouts)

```dart
abstract class MenuService {
  Stream<List<MenuModel>> menusDuJour();      // existant — menus actifs du jour, temps réel
  // NOUVEAU
  Stream<List<MenuModel>> menusSemaine();     // aujourd'hui + 6 jours, actifs, triés par date puis service
  Stream<List<MenuModel>> tousLesMenus();     // gérant : y compris inactifs, de aujourd'hui − 7 jours à + 30 jours
  Future<void> publierMenu(MenuDraft d);      // gérant. Lève menuAlreadyExists si (date, service) déjà pris
  Future<void> modifierMenu(String menuId, MenuDraft d); // gérant. Ajuste stockRestant selon la variation du stock
  Future<void> supprimerMenu(String menuId);  // gérant
}
```

### 5.3 `WalletService` (gérant)

```dart
abstract class WalletService {
  Stream<List<UserModel>> etudiants({String recherche = ''});   // filtre nom/email, insensible à la casse
  Future<RechargeResult> recharger({required String studentId, required int montant}); // 1 ≤ montant ≤ 100 000
  Stream<List<RechargeModel>> recharges({String? studentId, int limite = 50});
}
```

### 5.4 `OrderService` (étudiant connecté — l'uid est implicite)

```dart
abstract class OrderService {
  Future<OrderReceipt> commander(String menuId);   // atomique, idempotent (voir §7)
  Stream<List<OrderModel>> historique();           // plus récent d'abord
  Stream<TicketModel?> ticket(String ticketId);    // temps réel : passe à « used » quand l'agent valide
}
```

### 5.5 `TicketService` (agent / gérant)

```dart
abstract class TicketService {
  Future<TicketCheck> verifier(String qrPayload);       // lecture seule → valide | dejaUtilise | annule | invalide
  Future<TicketCheck> validerRetrait(String qrPayload); // atomique → servi | dejaUtilise | annule | invalide
  Stream<List<TicketModel>> validationsRecentes({int limite = 30}); // agent : ses dernières validations
}
```

### 5.6 `StatsService` (gérant)

```dart
abstract class StatsService {
  Stream<List<DailyStats>> parJour({int jours = 7});    // ordre chronologique
  Future<int> repasDisponibles(DateTime jour);          // somme des stocks restants des menus actifs du jour
}
```

### Fakes (pour développer l'UI sans Firebase)

`FakeAuthService` (existant), `FakeMenuService` (existant, étendu),
`FakeWalletService`, `FakeOrderService`, `FakeTicketService`, `FakeStatsService`
dans `lib/services/fake_*.dart`. Ils conservent l'état **en mémoire**, imitent
les erreurs (`insufficientBalance`, `outOfStock`, `dejaUtilise`…) et un délai de
~400 ms pour tester les états de chargement.

## 6. Rafraîchissement : rien à coder

| Donnée | Mécanisme | Conséquence pour l'UI |
|---|---|---|
| Solde | `AuthService.utilisateurStream` alimente `AuthGate`, qui reconstruit l'écran du rôle avec un `UserModel` à jour | Le solde de `StudentHomeScreen` change dès la commande validée |
| Stock | `StreamBuilder` sur `menusDuJour()` | Le badge « Épuisé » apparaît en direct |
| Statut d'un ticket | `OrderService.ticket(id)` | L'écran QR peut passer à « Retiré » en direct |
| Historique | `OrderService.historique()` | Nouvelle commande visible immédiatement |

## 7. Comportement attendu par flux

### Commander (écrans 6 → 7 → 8)
1. Écran 6 « Sélection du repas » : il reçoit un `MenuModel` (passé en argument de navigation) et `user.solde` pour afficher « Votre solde ».
2. Écran 7 « Confirmation » : affiche `solde`, `- prix`, `solde − prix`. Bouton **Confirmer** :
   ```dart
   setState(() => _loading = true);                 // bouton désactivé : OBLIGATOIRE
   try {
     final receipt = await orders.commander(menu.id);
     if (!mounted) return;
     // → écran 8 avec receipt.ticket (+ receipt.order pour la référence)
   } catch (e) {
     if (mounted) setState(() => _error = userMessage(e));
   } finally { if (mounted) setState(() => _loading = false); }
   ```
3. Écran 8 « Ticket QR » : `QrImageView(data: ticket.qrPayload)` (package `qr_flutter`). Texte : `ticket.nomPlat`, `ticket.service`, `ticket.dateService`, `ticket.reference`. Badge : `ticket.used ? 'Retiré' : 'Valide — À retirer'`.

> Désactiver le bouton pendant l'appel est la 1ʳᵉ protection contre les doubles
> clics ; la 2ᵉ est côté service (identifiant de commande déterministe
> `uid_menuId` : une seconde soumission est refusée ou renvoie le même résultat,
> jamais un second débit).

### Historique (écran 10)
`StreamBuilder<List<OrderModel>>` sur `orders.historique()`. Chip « À retirer » si `order.aRetirer`, « Retirée » si `statut == OrderStatus.servie`. Un tap ouvre l'écran QR via `orders.ticket(order.ticketId)`.

### Gérant
| Écran Stitch | Appel |
|---|---|
| 12 Gestion des menus | `menus.tousLesMenus()` ; formulaire → `publierMenu(MenuDraft)` / `modifierMenu` / `supprimerMenu` |
| 13 Étudiants | `wallet.etudiants(recherche: texte)` |
| 14 Rechargement | `wallet.recharger(studentId:, montant:)` → afficher `result.nouveauSolde` |
| 15 Statistiques | `stats.parJour(jours: 7)` (barres dessinées avec des widgets simples, pas de `fl_chart`) |
| 11 Tableau de bord | `stats.repasDisponibles(today)` + dernier élément de `stats.parJour(jours: 1)` |

### Agent (écrans 16 → 17)
```dart
// onDetect de mobile_scanner : ignorer les détections tant que _busy == true
final check = await tickets.verifier(rawValue);          // aperçu
// verdict valide  → afficher bouton « Valider le retrait »
final done = await tickets.validerRetrait(rawValue);     // au clic
// verdict servi / dejaUtilise / annule / invalide → écran 17 (3 variantes déjà maquettées)
```
`validerRetrait` est la seule opération qui consomme le ticket ; si deux agents
valident en même temps, **un seul** reçoit `servi`, l'autre reçoit `dejaUtilise`.
`ScannerScreen` utilise `mobile_scanner` ; un champ de saisie manuelle n'existe que sous `kDebugMode`
(pour tester sans caméra). Le bouton « Simuler un scan QR » de la maquette n'existe pas en production.

## 8. Pattern d'états UI standard

```dart
StreamBuilder<List<X>>(
  stream: service.flux(),
  builder: (context, snap) {
    if (snap.hasError) return MessageCard(userMessage(snap.error!));  // erreur
    if (!snap.hasData) return const Center(child: CircularProgressIndicator()); // chargement
    if (snap.data!.isEmpty) return MessageCard('Aucun élément.');     // vide
    return ...;                                                       // données
  },
);
```
Pour les actions : `_loading` / `_error` dans le `State` (comme dans `LoginScreen`).
**Actions sensibles hors ligne** : le service lève `network`, l'écran affiche le message.

## 9. Ce qui a changé dans les fichiers d'Abdouramane

| Fichier | Changement | Pourquoi |
|---|---|---|
| `lib/main.dart` | Initialisation Firebase / mode démo, services créés une fois, `MultiProvider`, localisation française. Le thème est déplacé tel quel dans `core/theme/app_theme.dart`. | Racine de composition |
| `screens/auth/auth_gate.dart` | `StreamBuilder` sur `utilisateurStream` (session persistante, solde à jour, routage par rôle, retour à la connexion en cas de déconnexion) | Session + solde temps réel |
| `screens/auth/login_screen.dart` | + lien « Mot de passe oublié ? » (+ `forgot_password_screen.dart`) | Réinitialisation du mot de passe |
| `screens/student/student_home_screen.dart` | le bouton « Commander ce repas » ouvre `MealSelectionScreen` (au lieu du message « à venir ») | Connexion au parcours de commande |
| `models/user_model.dart`, `menu_model.dart` | `double` → `int`, champs optionnels ajoutés (`stockInitial`, `actif`) | Montants exacts |
| `services/auth_service.dart`, `fake_auth_service.dart`, `menu_service.dart`, `fake_menu_service.dart` | nouvelles méthodes (§5) | Contrat étendu |
| `widgets/role_home_placeholder.dart` | **supprimé** (remplacé par les vrais tableaux de bord gérant et agent) | Plus de placeholder |
| `register_screen.dart`, `student_home_screen.dart` (reste), `login_screen.dart` (reste) | **inchangés** | — |

Écrans **créés** (maquettes 5, 6, 7, 8, 10 à 17, plus splash et mot de passe oublié) : voir
`lib/screens/{student,manager,agent,auth}/`. Ils respectent le design system (couleurs, rayons, `Card`,
`AbinciAppBarTitle`) ; Abdouramane peut les affiner visuellement sans toucher à la logique, qui est dans les services.

## 10. Référence rapide Firestore (pour information)

| Collection | Id | Écriture autorisée |
|---|---|---|
| `users` | uid Auth | création = étudiant, solde 0 ; mise à jour du solde **uniquement** via commande (étudiant) ou recharge (gérant) ; `role` immuable côté client |
| `menus` | `yyyy-MM-dd_service` | gérant ; l'étudiant ne peut que décrémenter le stock d'une unité avec une commande |
| `commandes` | `uid_menuId` | étudiant (création unique, statut `commandee`) ; agent/gérant (passage à `servie`) |
| `tickets` | UUID v4 (qrToken) | création par l'étudiant avec sa commande ; agent/gérant : `active` → `used` une fois ; lecture par id (pas de liste globale pour l'agent) |
| `recharges` | auto | gérant (création seule, jamais modifiée) |
| `stats` | `yyyy-MM-dd` | agent/gérant (incrément de `servis`) |

## 11. Limites connues

Voir « Limites connues » dans [`ARCHITECTURE.md`](ARCHITECTURE.md) §5 (transactions côté client protégées par
les règles, pas de notion de « jour courant » dans les règles, pas d'App Check, commande refusée hors ligne,
annulation / remboursement / expiration non implémentés).
