# Connecter ABINCI à Firebase

Aucune clé de compte de service n'est stockée dans le dépôt : les identifiants publics du client sont injectés au lancement avec
`--dart-define-from-file=firebase/env.json` (fichier ignoré par Git). Une fois `env.json` rempli,
le mode Firebase réel est actif.

## 1. Créer le projet (console Firebase)

1. <https://console.firebase.google.com> → **Ajouter un projet** (plan **Spark**, gratuit). Google Analytics : non nécessaire.
2. **Authentication → Sign-in method** → activer **E-mail/Mot de passe**.
3. **Firestore Database → Créer** → mode **production** → région européenne (ex. `europe-west1`).
   ⚠️ la région ne peut plus être modifiée ensuite.
4. **Paramètres du projet → Général → Vos applications → Ajouter une application Android**
   - Nom du package : **`com.emig.abinci`** (identique à `applicationId`).
   - Le fichier `google-services.json` téléchargé **n'est pas nécessaire** au projet (voir §2) mais il contient les 4 valeurs utiles.

## 2. Renseigner `firebase/env.json`

```bash
cp firebase/env.example.json firebase/env.json
```

Les 4 valeurs se trouvent dans `google-services.json` (ou dans Paramètres du projet → Vos applications → Configuration du SDK) :

| Clé de `env.json` | Dans `google-services.json` |
|---|---|
| `FIREBASE_PROJECT_ID` | `project_info.project_id` |
| `FIREBASE_MESSAGING_SENDER_ID` | `project_info.project_number` |
| `FIREBASE_APP_ID` | `client[0].client_info.mobilesdk_app_id` |
| `FIREBASE_API_KEY` | `client[0].api_key[0].current_key` |

> Ces valeurs identifient le projet mais ne sont pas des secrets (la sécurité repose sur les règles
> Firestore). Elles restent néanmoins hors du dépôt. **Ne mettez jamais** de clé de compte de service
> (`serviceAccount*.json`) dans le dépôt.

Lancer : `flutter run --dart-define-from-file=firebase/env.json`

## 3. Déployer règles et index

```bash
cd firebase && npm ci && cd ..            # Node.js 22 et npm requis
npx --prefix firebase firebase login
npx --prefix firebase firebase use --add   # choisir votre projet (ou : --project <id>)
npx --prefix firebase firebase deploy --only firestore:rules,firestore:indexes --project <id>
```

> **Sans le déploiement des règles, la base de production est inutilisable** (mode production = tout refusé) ;
> avec des règles permissives elle serait ouverte à tous : déployez uniquement `firestore.rules` de ce dépôt.

Les index composites peuvent mettre quelques minutes à se construire ; en cas d'erreur
`failed-precondition ... requires an index`, Firestore affiche dans les logs un lien de création direct.

## 4. Créer les comptes gérant et agent (environnement de confiance)

Tout le monde s'inscrit comme **étudiant** depuis l'application. Les rôles privilégiés s'attribuent hors de
l'application — un client ne peut jamais les modifier (règles Firestore).

**Méthode A — console Firebase (la plus simple)**
1. Inscrivez le compte dans l'application (ou créez-le dans Authentication → Utilisateurs), puis connectez-vous une fois (le profil est créé).
2. Firestore Database → collection `users` → document du compte → modifiez `role` en `manager` ou `agent`.
3. Déconnectez / reconnectez le compte dans l'application.

**Méthode B — script d'administration**
```bash
# Clé de compte de service : Paramètres du projet → Comptes de service → Générer une clé privée.
# Rangez-la HORS du dépôt.
export GOOGLE_APPLICATION_CREDENTIALS=$HOME/secrets/abinci-service-account.json
cd firebase && node tools/set-role.mjs gerant@exemple.com manager
```

## 5. Travailler en local avec l'émulateur (sans projet Firebase)

```bash
# Prérequis : JDK 21+ et Node.js 22
cd firebase && npm ci
npm run emulators          # Auth :9099, Firestore :8080, interface : http://localhost:4000

# Dans un autre terminal : comptes et menus de démonstration
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 \
FIREBASE_PROJECT_ID=demo-abinci npm run seed

# Lancer l'application contre l'émulateur
flutter run --dart-define=USE_EMULATOR=true                       # émulateur Android (10.0.2.2)
flutter run --dart-define=USE_EMULATOR=true --dart-define=EMULATOR_HOST=192.168.1.20   # téléphone (IP du PC)
```

En mode émulateur, aucune configuration réelle n'est nécessaire (projet `demo-abinci`). Les **règles de
`firestore.rules` sont appliquées** par l'émulateur : c'est le meilleur moyen de les valider avant le déploiement.

## 6. Dépannage

| Symptôme | Cause probable |
|---|---|
| Écran « Configuration Firebase manquante » | `env.json` absent ou option `--dart-define-from-file` oubliée |
| `permission-denied` partout | règles non déployées, ou profil sans rôle valide |
| `permission-denied` à l'inscription | e-mail du profil ≠ e-mail du compte Auth (le profil doit être créé par l'application) |
| `failed-precondition … index` | index composite en construction : `firebase deploy --only firestore:indexes` puis patienter |
| Connexion impossible sur l'émulateur depuis un téléphone | `EMULATOR_HOST` doit être l'IP du PC ; le pare-feu doit autoriser les ports 8080 et 9099 |
| Le compte est étudiant alors qu'il devrait être gérant | `role` modifié dans Firestore mais session non rafraîchie : le profil est écouté en temps réel, vérifiez le bon document `users/{uid}` |

## 7. E-mail de réinitialisation du mot de passe

Le lien « Mot de passe oublié ? » appelle `FirebaseAuth.sendPasswordResetEmail()` via le service
d'authentification. Dans **Authentication → Templates → Password reset**, configurez le nom d'expéditeur,
l'adresse de réponse et le texte en français. Vérifiez aussi dans **Authentication → Settings → Authorized
domains** que le domaine de l'action est autorisé et configurez l'URL de retour de l'action e-mail adaptée
à l'application. Firebase peut limiter les demandes répétées ; l'application affiche alors un message
générique de nouvelle tentative plus tard. La confirmation dans l'application ne révèle pas si le compte
existe. La livraison réelle des e-mails dépend du projet Firebase et doit être validée avec un compte de test.
