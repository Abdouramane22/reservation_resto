#!/usr/bin/env node
// Peuple l'ÉMULATEUR (jamais la production) avec des comptes et des menus de démonstration.
//
//   cd firebase
//   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 \
//   FIREBASE_PROJECT_ID=demo-abinci npm run seed
//
// Comptes créés (mot de passe 123456) : etudiant@test.com (5 000 FCFA),
// etudiant2@test.com (300 FCFA), gerant@test.com, agent@test.com.
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  console.error('Refus : ce script ne s\'exécute que contre l\'émulateur (FIRESTORE_EMULATOR_HOST et FIREBASE_AUTH_EMULATOR_HOST requis).');
  process.exit(1);
}

initializeApp({ projectId: process.env.FIREBASE_PROJECT_ID ?? 'demo-abinci' });
const auth = getAuth();
const db = getFirestore();

const accounts = [
  { email: 'etudiant@test.com', nom: 'Étudiant Test', role: 'student', solde: 5000 },
  { email: 'etudiant2@test.com', nom: 'Aïssa Moussa', role: 'student', solde: 300 },
  { email: 'gerant@test.com', nom: 'Gérant Test', role: 'manager', solde: 0 },
  { email: 'agent@test.com', nom: 'Agent Test', role: 'agent', solde: 0 },
];

for (const a of accounts) {
  let user;
  try {
    user = await auth.getUserByEmail(a.email);
  } catch {
    user = await auth.createUser({ email: a.email, password: '123456', displayName: a.nom });
  }
  await db.collection('users').doc(user.uid).set({
    nom: a.nom, email: a.email, emailLower: a.email, role: a.role, solde: a.solde,
    dateCreation: FieldValue.serverTimestamp(),
  });
  console.log(`✓ ${a.email} (${a.role})`);
}

const key = (offset) => {
  const d = new Date();
  d.setDate(d.getDate() + offset);
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
};
const menus = [
  [0, 'midi', 'Riz sauce arachide', 'Riz blanc, sauce arachide et poulet', 500, 40],
  [0, 'soir', 'Couscous au poisson', 'Couscous, légumes et poisson', 500, 30],
  [1, 'midi', 'Spaghetti bolognaise', 'Spaghetti, sauce à la viande hachée', 600, 30],
  [1, 'soir', 'Haricots et plantain', 'Haricots rouges et plantain frit', 500, 30],
  [2, 'midi', 'Riz gras', 'Riz gras au poulet', 500, 40],
];
for (const [offset, service, nomPlat, description, prix, stock] of menus) {
  const dateKey = key(offset);
  await db.collection('menus').doc(`${dateKey}_${service}`).set({
    dateKey, service, nomPlat, description, prix, stockInitial: stock, stockRestant: stock,
    actif: true, creePar: 'seed', creeLe: FieldValue.serverTimestamp(),
  });
  console.log(`✓ menu ${dateKey}_${service} — ${nomPlat}`);
}
console.log('Terminé.');
