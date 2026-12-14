# Générer l'APK

## 1. Livraison depuis GitHub Actions

Créer et pousser un tag `vX.Y.Z` déclenche `.github/workflows/release.yml`. Le workflow attend que toutes
les étapes CI passent, construit un APK release signé avec le keystore configuré et attache l'APK à une
GitHub Release. La publication est bloquée tant que les variables Firebase et secrets Android listés dans
[`CI_CD.md`](CI_CD.md) ne sont pas configurés. Aucun déploiement Firebase n'est effectué.

Pour un APK debug de validation, ouvrir le run CI de la branche et télécharger l'artefact `abinci-debug-apk`.

## 2. Pré-requis pour une compilation manuelle

- Flutter installé (`flutter doctor` sans erreur Android), `flutter pub get` exécuté.
- Projet Firebase configuré et règles déployées (`docs/FIREBASE_SETUP.md`), `firebase/env.json` rempli.
- Identifiant d'application : **`com.emig.abinci`** (ne plus le changer une fois l'app enregistrée dans Firebase).

## 3. APK de test (clé de debug)

```bash
flutter build apk --release --dart-define-from-file=firebase/env.json
# → build/app/outputs/flutter-apk/app-release.apk
```

Sans `android/key.properties`, Gradle utilise actuellement la clé de **debug** pour la variante release :
réservée aux tests et démonstrations, pas à une distribution ou mise à jour durable.

## 4. APK signé avec votre propre clé

```bash
# 1) Créer le keystore (une seule fois, à conserver précieusement et HORS du dépôt)
keytool -genkey -v -keystore ~/abinci-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias abinci

# 2) Créer android/key.properties (ignoré par Git)
cat > android/key.properties <<PROPS
storePassword=VOTRE_MOT_DE_PASSE
keyPassword=VOTRE_MOT_DE_PASSE
keyAlias=abinci
storeFile=/home/VOTRE_UTILISATEUR/abinci-release.jks
PROPS

# 3) Construire
flutter build apk --release --dart-define-from-file=firebase/env.json
```

Variantes : `flutter build apk --split-per-abi ...` (APK plus légers par architecture),
`flutter build appbundle ...` (Google Play).

Installation sur un téléphone : `adb install build/app/outputs/flutter-apk/app-release.apk`
ou copie du fichier + autorisation d'installation depuis une source inconnue.

## 5. Vérifications avant remise

- [ ] `flutter analyze` et `flutter test` passent ; `npm run test:rules` passe.
- [ ] Règles et index déployés sur le projet **réel** (`firebase deploy --only firestore:rules,firestore:indexes`).
- [ ] Comptes gérant et agent créés (`docs/FIREBASE_SETUP.md` §4).
- [ ] Au moins un menu publié pour aujourd'hui ; recette `docs/TESTING.md` §4 déroulée sur l'APK de release.
- [ ] Aucun fichier sensible dans Git : `git status` ne doit lister ni `env.json`, ni `*.jks`, ni `key.properties`, ni `serviceAccount*.json`, ni `google-services.json`.
- [ ] Le mode démo (`USE_FAKES`) n'est **pas** activé dans le build de production (il ne l'est que par `--dart-define`).
- [ ] Le champ de saisie manuelle du scanner (« DEBUG ») n'apparaît pas en release (protégé par `kDebugMode`).

## 6. Points d'attention en production

Voir « Limites connues » dans `docs/ARCHITECTURE.md` : transactions côté client protégées par les règles ;
envisager des Cloud Functions pour un déploiement à grande échelle.
