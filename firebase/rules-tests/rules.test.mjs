// Tests des règles Firestore d'ABINCI.
// Les transactions ci-dessous reproduisent EXACTEMENT celles de l'application
// Flutter (FirestoreOrderService, FirestoreWalletService, FirestoreTicketService).
//
// Exécution :  cd firebase && npm ci && npm run test:rules
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const TOKEN_1 = '3f2b8c1e-5a4d-4e7b-9c10-0a1b2c3d4e5f';
const TOKEN_2 = '9a8b7c6d-1e2f-4a3b-8c4d-5e6f7a8b9c0d';
const DAY = '2026-12-14';
const MIDI = `${DAY}_midi`;
const SOIR = `${DAY}_soir`; // stock 0
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-abinci',
    firestore: {
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});
after(async () => env?.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const user = (nom, role, solde) => ({
      nom, email: `${nom}@test.com`, emailLower: `${nom}@test.com`, role, solde,
      dateCreation: serverTimestamp(),
    });
    await setDoc(doc(db, 'users/stu1'), user('stu1', 'student', 5000));
    await setDoc(doc(db, 'users/stu2'), user('stu2', 'student', 100));
    await setDoc(doc(db, 'users/mgr1'), user('mgr1', 'manager', 0));
    await setDoc(doc(db, 'users/agt1'), user('agt1', 'agent', 0));
    await setDoc(doc(db, 'users/agt2'), user('agt2', 'agent', 0));
    const menu = (service, nomPlat, prix, initial, restant) => ({
      dateKey: DAY, service, nomPlat, description: '', prix, stockInitial: initial,
      stockRestant: restant, actif: true, creePar: 'mgr1', creeLe: serverTimestamp(),
    });
    await setDoc(doc(db, `menus/${MIDI}`), menu('midi', 'Riz', 500, 10, 10));
    await setDoc(doc(db, `menus/${SOIR}`), menu('soir', 'Couscous', 500, 5, 0));
  });
});

const as = (uid, email = `${uid}@test.com`) => env.authenticatedContext(uid, { email }).firestore();

// ---- Transactions de l'application (avec possibilité de les falsifier) ----
async function placeOrder(db, uid, menuId, token, tamper = {}) {
  const orderId = `${uid}_${menuId}`;
  const userRef = doc(db, 'users', uid);
  const menuRef = doc(db, 'menus', menuId);
  const orderRef = doc(db, 'commandes', orderId);
  const ticketRef = doc(db, 'tickets', token);
  return runTransaction(db, async (tx) => {
    const u = (await tx.get(userRef)).data();
    const m = (await tx.get(menuRef)).data();
    await tx.get(orderRef);
    if (!tamper.skipDebit) {
      tx.update(userRef, { solde: u.solde - (tamper.debit ?? m.prix), lastOpId: orderId });
    }
    if (!tamper.skipStock) {
      tx.update(menuRef, { stockRestant: m.stockRestant - (tamper.stockStep ?? 1), lastOrderId: orderId });
    }
    tx.set(orderRef, {
      studentId: uid, menuId, nomPlat: m.nomPlat, prix: tamper.prix ?? m.prix, service: m.service,
      dateService: m.dateKey, dateCommande: serverTimestamp(), statut: 'commandee',
      ticketId: token, reference: 'AB-261214-TEST',
    });
    if (!tamper.skipTicket) {
      tx.set(ticketRef, {
        commandeId: orderId, studentId: uid, qrToken: token, statut: 'active', nomPlat: m.nomPlat,
        service: m.service, dateService: m.dateKey, reference: 'AB-261214-TEST', creeLe: serverTimestamp(),
      });
    }
  });
}

async function recharge(db, managerUid, studentId, montant, tamper = {}) {
  const rechargeRef = doc(collection(db, 'recharges'));
  const studentRef = doc(db, 'users', studentId);
  return runTransaction(db, async (tx) => {
    const s = (await tx.get(studentRef)).data();
    tx.set(rechargeRef, {
      studentId, studentNom: s.nom, managerId: managerUid, montant, date: serverTimestamp(), type: 'recharge',
    });
    tx.update(studentRef, { solde: s.solde + (tamper.credit ?? montant), lastOpId: rechargeRef.id });
  });
}

async function scan(db, agentUid, token, tamper = {}) {
  const ticketRef = doc(db, 'tickets', token);
  return runTransaction(db, async (tx) => {
    const t = (await tx.get(ticketRef)).data();
    const orderRef = doc(db, 'commandes', t.commandeId);
    await tx.get(orderRef);
    const statRef = doc(db, 'stats', t.dateService);
    const stat = (await tx.get(statRef)).data() ?? { servis: 0, servisMidi: 0, servisSoir: 0 };
    tx.update(ticketRef, { statut: tamper.statut ?? 'used', usedAt: serverTimestamp(), scannePar: agentUid });
    if (!tamper.skipOrder) tx.update(orderRef, { statut: 'servie', servieLe: serverTimestamp() });
    if (!tamper.skipStats) {
      const midi = t.service === 'midi' ? 1 : 0;
      tx.set(statRef, {
        dateKey: t.dateService,
        servis: stat.servis + (tamper.statStep ?? 1),
        servisMidi: stat.servisMidi + (tamper.swapServiceCounts ? 1 - midi : midi),
        servisSoir: stat.servisSoir + (tamper.swapServiceCounts ? midi : 1 - midi),
        lastTicketId: token,
        maj: serverTimestamp(),
      });
    }
  });
}

// =============================================================================
describe('Profils et rôles', () => {
  it('un utilisateur peut uniquement modifier son nom affiché', async () => {
    const db = as('stu1');
    await assertSucceeds(updateDoc(doc(db, 'users/stu1'), { nom: 'Nouveau nom' }));
    await assertFails(updateDoc(doc(db, 'users/stu1'), { nom: ' ' }));
    await assertFails(updateDoc(doc(db, 'users/stu1'), { nom: 'x'.repeat(81) }));
    await assertFails(updateDoc(doc(db, 'users/stu1'), { email: 'other@test.com' }));
    await assertFails(updateDoc(doc(db, 'users/stu1'), { nom: 'Autre', role: 'manager' }));
  });

  it('les notifications sont privées et seul le propriétaire peut les marquer lues', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/stu1/notifications/n1'), {
        title: 'Commande confirmée', body: 'Ticket prêt', category: 'order',
        createdAt: serverTimestamp(), lu: false,
      });
    });
    const owner = as('stu1');
    await assertSucceeds(getDoc(doc(owner, 'users/stu1/notifications/n1')));
    await assertSucceeds(getDocs(collection(owner, 'users/stu1/notifications')));
    await assertFails(getDoc(doc(as('stu2'), 'users/stu1/notifications/n1')));
    await assertSucceeds(updateDoc(doc(owner, 'users/stu1/notifications/n1'), { lu: true }));
    await assertFails(updateDoc(doc(owner, 'users/stu1/notifications/n1'), { title: 'Altéré' }));
    await assertFails(setDoc(doc(owner, 'users/stu1/notifications/client'), { title: 'Faux' }));
    await assertFails(deleteDoc(doc(owner, 'users/stu1/notifications/n1')));
  });

  it('un nouvel utilisateur crée son profil étudiant (solde 0)', async () => {
    const db = as('nouveau', 'nouveau@test.com');
    await assertSucceeds(setDoc(doc(db, 'users/nouveau'), {
      nom: 'Nouveau', email: 'nouveau@test.com', emailLower: 'nouveau@test.com',
      role: 'student', solde: 0, dateCreation: serverTimestamp(),
    }));
  });

  it('refuse un profil créé avec le rôle gérant ou agent', async () => {
    for (const role of ['manager', 'agent']) {
      const db = as('pirate', 'pirate@test.com');
      await assertFails(setDoc(doc(db, 'users/pirate'), {
        nom: 'Pirate', email: 'pirate@test.com', emailLower: 'pirate@test.com',
        role, solde: 0, dateCreation: serverTimestamp(),
      }));
    }
  });

  it('refuse un profil créé avec un solde non nul', async () => {
    const db = as('riche', 'riche@test.com');
    await assertFails(setDoc(doc(db, 'users/riche'), {
      nom: 'Riche', email: 'riche@test.com', emailLower: 'riche@test.com',
      role: 'student', solde: 100000, dateCreation: serverTimestamp(),
    }));
  });

  it('refuse de créer le profil d\'un autre utilisateur', async () => {
    const db = as('pirate', 'pirate@test.com');
    await assertFails(setDoc(doc(db, 'users/victime'), {
      nom: 'X', email: 'pirate@test.com', emailLower: 'pirate@test.com',
      role: 'student', solde: 0, dateCreation: serverTimestamp(),
    }));
  });

  it('un étudiant ne peut pas modifier son solde', async () => {
    const db = as('stu1');
    await assertFails(updateDoc(doc(db, 'users/stu1'), { solde: 999999 }));
    await assertFails(updateDoc(doc(db, 'users/stu1'), { solde: 999999, lastOpId: 'x' }));
  });

  it('un étudiant ne peut pas devenir gérant ou agent', async () => {
    const db = as('stu1');
    await assertFails(updateDoc(doc(db, 'users/stu1'), { role: 'manager' }));
    await assertFails(updateDoc(doc(db, 'users/stu1'), { role: 'agent' }));
  });

  it('même le gérant ne peut pas changer un rôle depuis le client', async () => {
    const db = as('mgr1');
    await assertFails(updateDoc(doc(db, 'users/stu1'), { role: 'manager' }));
    await assertFails(updateDoc(doc(db, 'users/mgr1'), { role: 'manager', solde: 5 }));
  });

  it('lecture : chacun lit son profil, le gérant lit tous les profils, pas les autres', async () => {
    await assertSucceeds(getDoc(doc(as('stu1'), 'users/stu1')));
    await assertFails(getDoc(doc(as('stu1'), 'users/stu2')));
    await assertSucceeds(getDoc(doc(as('mgr1'), 'users/stu2')));
    await assertSucceeds(getDocs(query(collection(as('mgr1'), 'users'), where('role', '==', 'student'))));
    await assertFails(getDocs(query(collection(as('stu1'), 'users'), where('role', '==', 'student'))));
    await assertFails(getDoc(doc(as('agt1'), 'users/stu1')));
  });

  it('non authentifié : aucun accès', async () => {
    const anon = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(anon, `menus/${MIDI}`)));
    await assertFails(getDoc(doc(anon, 'users/stu1')));
  });

  it('suppression de profil interdite', async () => {
    await assertFails(deleteDoc(doc(as('stu1'), 'users/stu1')));
    await assertFails(deleteDoc(doc(as('mgr1'), 'users/stu1')));
  });
});

// =============================================================================
describe('Menus', () => {
  const newMenu = (day, service) => ({
    dateKey: day, service, nomPlat: 'Pâtes', description: 'Plat du jour', prix: 600,
    stockInitial: 20, stockRestant: 20, actif: true, creePar: 'mgr1', creeLe: serverTimestamp(),
  });

  it('tous les utilisateurs connectés lisent les menus', async () => {
    for (const uid of ['stu1', 'agt1', 'mgr1']) {
      await assertSucceeds(getDoc(doc(as(uid), `menus/${MIDI}`)));
    }
  });

  it('le gérant crée, modifie et supprime un menu', async () => {
    const db = as('mgr1');
    await assertSucceeds(setDoc(doc(db, 'menus/2026-12-15_midi'), newMenu('2026-12-15', 'midi')));
    await assertSucceeds(updateDoc(doc(db, 'menus/2026-12-15_midi'), { prix: 700, stockInitial: 30, stockRestant: 30 }));
    await assertSucceeds(deleteDoc(doc(db, 'menus/2026-12-15_midi')));
  });

  it('refuse un identifiant de menu incohérent, un prix invalide ou un stock incohérent', async () => {
    const db = as('mgr1');
    await assertFails(setDoc(doc(db, 'menus/n-importe-quoi'), newMenu('2026-12-15', 'midi')));
    await assertFails(setDoc(doc(db, 'menus/2026-12-15_midi'), { ...newMenu('2026-12-15', 'midi'), prix: -5 }));
    await assertFails(setDoc(doc(db, 'menus/2026-12-15_midi'), { ...newMenu('2026-12-15', 'midi'), prix: 12.5 }));
    await assertFails(setDoc(doc(db, 'menus/2026-12-15_midi'), { ...newMenu('2026-12-15', 'midi'), stockRestant: 99 }));
  });

  it('étudiant et agent ne peuvent pas gérer les menus', async () => {
    for (const uid of ['stu1', 'agt1']) {
      const db = as(uid);
      await assertFails(setDoc(doc(db, 'menus/2026-12-16_midi'), newMenu('2026-12-16', 'midi')));
      await assertFails(updateDoc(doc(db, `menus/${MIDI}`), { prix: 1 }));
      await assertFails(deleteDoc(doc(db, `menus/${MIDI}`)));
    }
  });

  it('un étudiant ne peut pas décrémenter le stock sans commande', async () => {
    await assertFails(updateDoc(doc(as('stu1'), `menus/${MIDI}`), { stockRestant: 9, lastOrderId: 'x' }));
    await assertFails(updateDoc(doc(as('stu1'), `menus/${MIDI}`), { stockRestant: 0 }));
  });
});

// =============================================================================
describe('Commandes', () => {
  it('commande légitime : débit exact, stock −1, commande et ticket créés', async () => {
    const db = as('stu1');
    await assertSucceeds(placeOrder(db, 'stu1', MIDI, TOKEN_1));
    let admin;
    await env.withSecurityRulesDisabled(async (ctx) => {
      const u = (await getDoc(doc(ctx.firestore(), 'users/stu1'))).data();
      const m = (await getDoc(doc(ctx.firestore(), `menus/${MIDI}`))).data();
      admin = { solde: u.solde, stock: m.stockRestant };
    });
    if (admin.solde !== 4500 || admin.stock !== 9) throw new Error(`état final incohérent : ${JSON.stringify(admin)}`);
  });

  it('refuse une deuxième commande du même menu (aucun second débit)', async () => {
    const db = as('stu1');
    await assertSucceeds(placeOrder(db, 'stu1', MIDI, TOKEN_1));
    await assertFails(placeOrder(db, 'stu1', MIDI, TOKEN_2));
  });

  it('refuse une commande dont le débit est inférieur au prix', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1, { debit: 100 }));
  });

  it('refuse une commande à prix falsifié', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1, { prix: 1, debit: 1 }));
  });

  it('refuse commande + ticket sans débit du solde', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1, { skipDebit: true }));
  });

  it('refuse commande + ticket sans décrément du stock', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1, { skipStock: true }));
  });

  it('refuse un décrément de stock supérieur à 1', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1, { stockStep: 2 }));
  });

  it('refuse une commande sans ticket', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1, { skipTicket: true }));
  });

  it('refuse une commande sur un menu épuisé', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', SOIR, TOKEN_1));
  });

  it('refuse un identifiant de ticket non UUID v4 (devinable)', async () => {
    await assertFails(placeOrder(as('stu1'), 'stu1', MIDI, 'ticket-1234'));
  });

  it('refuse de commander au nom d\'un autre étudiant', async () => {
    await assertFails(placeOrder(as('stu2'), 'stu1', MIDI, TOKEN_1));
  });

  it('un débit seul (sans commande) est refusé', async () => {
    await assertFails(updateDoc(doc(as('stu1'), 'users/stu1'), { solde: 4500, lastOpId: 'stu1_x' }));
  });

  it('l\'agent et le gérant ne peuvent pas commander', async () => {
    await assertFails(placeOrder(as('agt1'), 'agt1', MIDI, TOKEN_1));
    await assertFails(placeOrder(as('mgr1'), 'mgr1', MIDI, TOKEN_1));
  });

  it('lecture : un étudiant ne lit que ses commandes ; le gérant lit tout', async () => {
    await placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1);
    await assertSucceeds(getDocs(query(collection(as('stu1'), 'commandes'), where('studentId', '==', 'stu1'))));
    await assertFails(getDocs(query(collection(as('stu2'), 'commandes'), where('studentId', '==', 'stu1'))));
    await assertFails(getDocs(collection(as('stu1'), 'commandes')));
    await assertSucceeds(getDocs(collection(as('mgr1'), 'commandes')));
    await assertFails(getDoc(doc(as('stu2'), `commandes/stu1_${MIDI}`)));
  });

  it('une commande ne peut pas être modifiée ni supprimée par l\'étudiant', async () => {
    await placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1);
    const ref = doc(as('stu1'), `commandes/stu1_${MIDI}`);
    await assertFails(updateDoc(ref, { statut: 'servie' }));
    await assertFails(updateDoc(ref, { prix: 0 }));
    await assertFails(deleteDoc(ref));
  });
});

// =============================================================================
describe('Recharges', () => {
  it('le gérant recharge : solde augmenté du montant exact + opération enregistrée', async () => {
    await assertSucceeds(recharge(as('mgr1'), 'mgr1', 'stu1', 2000));
  });

  it('refuse un crédit différent du montant enregistré', async () => {
    await assertFails(recharge(as('mgr1'), 'mgr1', 'stu1', 2000, { credit: 50000 }));
  });

  it('refuse les montants invalides', async () => {
    for (const m of [0, -100, 100001, 10.5]) {
      await assertFails(recharge(as('mgr1'), 'mgr1', 'stu1', m));
    }
  });

  it('un étudiant ne peut pas se recharger', async () => {
    await assertFails(recharge(as('stu1'), 'stu1', 'stu1', 5000));
  });

  it('un agent ne peut pas recharger un compte', async () => {
    await assertFails(recharge(as('agt1'), 'agt1', 'stu1', 5000));
  });

  it('une recharge ne peut pas viser un non-étudiant ni usurper un autre gérant', async () => {
    await assertFails(recharge(as('mgr1'), 'mgr1', 'agt1', 1000));
    await assertFails(recharge(as('mgr1'), 'autre-gerant', 'stu1', 1000));
  });

  it('une recharge enregistrée est immuable', async () => {
    await recharge(as('mgr1'), 'mgr1', 'stu1', 1000);
    let list;
    await env.withSecurityRulesDisabled(async (ctx) => {
      list = await getDocs(collection(ctx.firestore(), 'recharges'));
    });
    const ref = doc(as('mgr1'), `recharges/${list.docs[0].id}`);
    await assertFails(updateDoc(ref, { montant: 99999 }));
    await assertFails(deleteDoc(ref));
  });

  it('lecture : le gérant lit toutes les recharges, un étudiant seulement les siennes', async () => {
    await recharge(as('mgr1'), 'mgr1', 'stu1', 1000);
    await assertSucceeds(getDocs(collection(as('mgr1'), 'recharges')));
    await assertSucceeds(getDocs(query(collection(as('stu1'), 'recharges'), where('studentId', '==', 'stu1'))));
    await assertFails(getDocs(collection(as('stu1'), 'recharges')));
    await assertFails(getDocs(query(collection(as('stu2'), 'recharges'), where('studentId', '==', 'stu1'))));
  });
});

// =============================================================================
describe('Tickets et validation', () => {
  beforeEach(async () => {
    await placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1);
  });

  it('l\'agent valide un ticket actif (ticket, commande et statistiques en une transaction)', async () => {
    await assertSucceeds(scan(as('agt1'), 'agt1', TOKEN_1));
  });

  it('un ticket déjà utilisé ne peut pas être réutilisé (même par un autre agent)', async () => {
    await assertSucceeds(scan(as('agt1'), 'agt1', TOKEN_1));
    await assertFails(scan(as('agt2'), 'agt2', TOKEN_1));
    await assertFails(scan(as('agt1'), 'agt1', TOKEN_1));
  });

  it('refuse une validation sans passage de la commande à « servie »', async () => {
    await assertFails(scan(as('agt1'), 'agt1', TOKEN_1, { skipOrder: true }));
  });

  it('refuse une validation sans incrément de statistiques', async () => {
    await assertFails(scan(as('agt1'), 'agt1', TOKEN_1, { skipStats: true }));
  });

  it('refuse un incrément de statistiques supérieur à 1', async () => {
    await assertFails(scan(as('agt1'), 'agt1', TOKEN_1, { statStep: 5 }));
  });

  it('refuse de comptabiliser un ticket dans le mauvais service', async () => {
    await assertFails(scan(as('agt1'), 'agt1', TOKEN_1, { swapServiceCounts: true }));
  });

  it('refuse de remettre un ticket à « active » ou de l\'annuler via la validation', async () => {
    await assertSucceeds(scan(as('agt1'), 'agt1', TOKEN_1));
    await assertFails(updateDoc(doc(as('agt1'), `tickets/${TOKEN_1}`), { statut: 'active' }));
    await assertFails(updateDoc(doc(as('mgr1'), `tickets/${TOKEN_1}`), { statut: 'active' }));
  });

  it('un étudiant ne peut pas valider un ticket (le sien ou celui d\'un autre)', async () => {
    await assertFails(scan(as('stu1'), 'stu1', TOKEN_1));
    await assertFails(updateDoc(doc(as('stu2'), `tickets/${TOKEN_1}`), { statut: 'used', usedAt: serverTimestamp(), scannePar: 'stu2' }));
  });

  it('un agent ne peut pas falsifier l\'identité du valideur', async () => {
    await assertFails(scan(as('agt1'), 'agt2', TOKEN_1));
  });

  it('lecture : l\'agent lit un ticket par identifiant mais ne peut pas lister les tickets', async () => {
    await assertSucceeds(getDoc(doc(as('agt1'), `tickets/${TOKEN_1}`)));
    await assertFails(getDocs(collection(as('agt1'), 'tickets')));
    await assertFails(getDocs(query(collection(as('agt1'), 'tickets'), where('studentId', '==', 'stu1'))));
  });

  it('l\'agent liste uniquement les tickets qu\'il a validés', async () => {
    await scan(as('agt1'), 'agt1', TOKEN_1);
    await assertSucceeds(getDocs(query(collection(as('agt1'), 'tickets'), where('scannePar', '==', 'agt1'))));
    await assertFails(getDocs(query(collection(as('agt1'), 'tickets'), where('scannePar', '==', 'agt2'))));
  });

  it('un étudiant lit son ticket mais pas celui d\'un autre', async () => {
    await assertSucceeds(getDoc(doc(as('stu1'), `tickets/${TOKEN_1}`)));
    await assertFails(getDoc(doc(as('stu2'), `tickets/${TOKEN_1}`)));
    await assertSucceeds(getDocs(query(collection(as('stu1'), 'tickets'), where('studentId', '==', 'stu1'))));
    await assertFails(getDocs(query(collection(as('stu2'), 'tickets'), where('studentId', '==', 'stu1'))));
  });

  it('un ticket ne peut pas être supprimé', async () => {
    await assertFails(deleteDoc(doc(as('stu1'), `tickets/${TOKEN_1}`)));
    await assertFails(deleteDoc(doc(as('mgr1'), `tickets/${TOKEN_1}`)));
  });
});

// =============================================================================
describe('Statistiques', () => {
  it('lecture : le gérant lit les statistiques ; l\'étudiant non', async () => {
    await assertSucceeds(getDocs(collection(as('mgr1'), 'stats')));
    await assertFails(getDocs(collection(as('stu1'), 'stats')));
    await assertFails(getDoc(doc(as('stu1'), `stats/${DAY}`)));
  });

  it('impossible d\'incrémenter les statistiques sans consommer un ticket', async () => {
    const db = as('agt1');
    await assertFails(setDoc(doc(db, `stats/${DAY}`), {
      dateKey: DAY, servis: 1, servisMidi: 1, servisSoir: 0, lastTicketId: TOKEN_1, maj: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(as('stu1'), `stats/${DAY}`), {
      dateKey: DAY, servis: 1, servisMidi: 1, servisSoir: 0, lastTicketId: TOKEN_1, maj: serverTimestamp(),
    }));
  });

  it('les statistiques ne peuvent pas être supprimées', async () => {
    await placeOrder(as('stu1'), 'stu1', MIDI, TOKEN_1);
    await scan(as('agt1'), 'agt1', TOKEN_1);
    await assertFails(deleteDoc(doc(as('mgr1'), `stats/${DAY}`)));
  });
});

describe('Accès par défaut', () => {
  it('toute collection non prévue est inaccessible', async () => {
    await assertFails(getDocs(collection(as('mgr1'), 'secret')));
    await assertFails(setDoc(doc(as('mgr1'), 'secret/x'), { a: 1 }));
  });
});
