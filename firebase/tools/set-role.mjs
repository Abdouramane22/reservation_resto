#!/usr/bin/env node
// Attribue le rôle « manager » ou « agent » à un compte existant.
// ENVIRONNEMENT DE CONFIANCE UNIQUEMENT : ce script utilise le SDK Admin
// (qui contourne les règles Firestore). Il n'est jamais embarqué dans l'application.
//
// Usage :
//   export GOOGLE_APPLICATION_CREDENTIALS=/chemin/serviceAccount.json   # hors dépôt !
//   node tools/set-role.mjs email@exemple.com manager
//
// L'utilisateur doit déjà s'être inscrit dans l'application (profil créé).
import { readFileSync } from 'node:fs';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const [email, role] = process.argv.slice(2);
if (!email || !['manager', 'agent', 'student'].includes(role)) {
  console.error('Usage : node tools/set-role.mjs <email> <manager|agent|student>');
  process.exit(1);
}
if (!process.env.GOOGLE_APPLICATION_CREDENTIALS && !process.env.FIRESTORE_EMULATOR_HOST) {
  console.error('Définissez GOOGLE_APPLICATION_CREDENTIALS (clé de compte de service, hors du dépôt).');
  process.exit(1);
}

const projectId = process.env.FIREBASE_PROJECT_ID
  ?? (process.env.GOOGLE_APPLICATION_CREDENTIALS
        ? JSON.parse(readFileSync(process.env.GOOGLE_APPLICATION_CREDENTIALS, 'utf8')).project_id
        : 'demo-abinci');
initializeApp({ credential: process.env.FIRESTORE_EMULATOR_HOST ? undefined : applicationDefault(), projectId });

const user = await getAuth().getUserByEmail(email);
const ref = getFirestore().collection('users').doc(user.uid);
const snap = await ref.get();
if (!snap.exists) {
  console.error(`Aucun profil Firestore pour ${email} : l'utilisateur doit d'abord se connecter une fois dans l'application.`);
  process.exit(1);
}
await ref.update({ role });
console.log(`OK : ${email} (${user.uid}) a maintenant le rôle « ${role} ».`);
