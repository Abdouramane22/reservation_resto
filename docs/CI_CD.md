# GitHub Actions CI/CD

## CI

`.github/workflows/ci.yml` runs for pull requests targeting `main` or `feat/logic`, pushes to either branch,
and as a reusable workflow in the release pipeline. It uses Flutter 3.47.7 (bundled Dart 3.13.5), Java 21,
and Node.js 22. This pinned Flutter release meets the Dart SDK constraint declared by `pubspec.yaml`
(`^3.13.5`); `flutter pub get` enforces it during the job. The workflow then formats/analyzes/tests Dart,
checks Firebase configuration, tests Firestore rules in the Emulator Suite, and builds/uploads a debug APK.
It also fails if `flutter pub get` changes the committed `pubspec.lock`, and uploads the resolved lockfile as
`abinci-pubspec-lock` even when that check fails. The current lockfile predates the Firebase dependencies;
after the first successful dependency resolution, review that artifact and commit its contents before treating
CI as green or tagging a release.

The debug APK is attached to the successful run as `abinci-debug-apk` for 14 days. Open the run under the
repository's **Actions** tab and download it from **Artifacts**.

## Release

Pushing a tag matching `v*.*.*` (for example `v1.0.0`) triggers `.github/workflows/release.yml`. It first
runs the reusable CI workflow. Only after CI passes does it compile a release APK and create a GitHub Release
with generated notes and the APK attached. It does not deploy to Firebase or any production service.

Before creating a release tag, configure these repository **Variables** with the Android app values from
Firebase project settings. Firebase client identifiers are bundled into the APK and are not privileged
credentials:

| Variable | Value |
|---|---|
| `FIREBASE_API_KEY` | Android Firebase API key |
| `FIREBASE_APP_ID` | Android Firebase app ID |
| `FIREBASE_PROJECT_ID` | Firebase project ID |
| `FIREBASE_MESSAGING_SENDER_ID` | Firebase sender ID / project number |

Configure these repository **Secrets** for a durable release signature. Generate and retain the keystore
securely; the base64 value is `base64 -w0 abinci-release.jks` on Linux. Do not commit the keystore or its
passwords.

| Secret | Purpose |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded release keystore |
| `ANDROID_KEY_ALIAS` | Alias inside the keystore |
| `ANDROID_KEY_PASSWORD` | Key password |
| `ANDROID_STORE_PASSWORD` | Keystore password |

The release job fails before building if any required variable or secret is missing. CI debug builds need no
Firebase configuration, account, or signing secret. Keep the keystore and passwords backed up: changing the
signing key prevents upgrades over APKs signed with the old key.

## Permissions and controls

CI has read-only repository permissions. The release workflow has `contents: write` only to publish a
GitHub Release after successful validation. Workflows use GitHub-hosted runners; no Firebase production
credentials, service account, or deployment token is used. Releases are triggered by tags, so protect tag
creation in the repository settings if publication requires review.
