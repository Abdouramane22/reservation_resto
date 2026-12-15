import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, test } from 'node:test';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

import {
  orderCreatedNotification,
  orderStatusNotification,
  rechargeNotification,
} from '../notification_payloads.js';

test('les notifications de commande et recharge proviennent des données métier', () => {
  assert.deepEqual(
    orderCreatedNotification({
      studentId: 'stu1', ticketId: 'ticket1', reference: 'AB-1', nomPlat: 'Riz',
    }),
    {
      title: 'Commande confirmée',
      body: 'Votre ticket AB-1 est disponible pour Riz.',
      category: 'order',
      destinationType: 'ticket',
      destinationId: 'ticket1',
    },
  );
  assert.equal(orderStatusNotification({ studentId: 'stu1' }, 'commandee'), null);
  assert.equal(orderStatusNotification({ studentId: 'stu1' }, 'servie').title, 'Repas retiré');
  assert.equal(rechargeNotification({ studentId: 'stu1', montant: 1000 }).body,
    'Votre compte a été crédité de 1000 FCFA.');
  assert.equal(rechargeNotification({ studentId: 'stu1', montant: 1.5 }), null);
});

const app = getApps()[0] ?? initializeApp({ projectId: 'demo-abinci' });
const db = getFirestore(app);

async function waitForDocument(path) {
  const ref = db.doc(path);
  for (let attempt = 0; attempt < 40; attempt++) {
    const snapshot = await ref.get();
    if (snapshot.exists) return snapshot.data();
    await new Promise((resolve) => setTimeout(resolve, 250));
  }
  throw new Error(`La notification n'a pas été créée : ${path}`);
}

after(async () => {
  await app.delete();
});

test('l’événement de commande crée une notification privée et navigable', async () => {
  const suffix = randomUUID();
  const studentId = `student-${suffix}`;
  const orderId = `order-${suffix}`;
  const ticketId = randomUUID();
  await db.doc(`commandes/${orderId}`).set({
    studentId, ticketId, reference: 'AB-TEST', nomPlat: 'Repas test', statut: 'commandee',
  });

  const notification = await waitForDocument(
    `users/${studentId}/notifications/commande-${orderId}`,
  );
  assert.equal(notification.category, 'order');
  assert.equal(notification.destinationType, 'ticket');
  assert.equal(notification.destinationId, ticketId);
  assert.equal(notification.lu, false);

  await db.doc(`users/${studentId}/notifications/commande-${orderId}`).delete();
  await db.doc(`commandes/${orderId}`).delete();
});

test('l’événement de recharge crée une notification avec le montant enregistré', async () => {
  const suffix = randomUUID();
  const studentId = `student-${suffix}`;
  const rechargeId = `recharge-${suffix}`;
  await db.doc(`recharges/${rechargeId}`).set({
    studentId, managerId: 'manager-test', montant: 2500, type: 'recharge',
  });

  const notification = await waitForDocument(
    `users/${studentId}/notifications/recharge-${rechargeId}`,
  );
  assert.equal(notification.category, 'recharge');
  assert.equal(notification.body, 'Votre compte a été crédité de 2500 FCFA.');
  assert.equal(notification.destinationId, rechargeId);

  await db.doc(`users/${studentId}/notifications/recharge-${rechargeId}`).delete();
  await db.doc(`recharges/${rechargeId}`).delete();
});
