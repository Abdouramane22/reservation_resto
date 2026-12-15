import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { onDocumentCreated, onDocumentUpdated } from 'firebase-functions/v2/firestore';

import {
  orderCreatedNotification,
  orderStatusNotification,
  rechargeNotification,
} from './notification_payloads.js';

initializeApp();

const db = getFirestore();

async function createNotification(uid, id, payload) {
  if (!uid || !payload) return;
  const ref = db.doc(`users/${uid}/notifications/${id}`);
  try {
    await ref.create({
      ...payload,
      destinationId: payload.destinationId ?? null,
      createdAt: FieldValue.serverTimestamp(),
      lu: false,
    });
  } catch (error) {
    if (error.code === 6 || error.code === 'already-exists') return;
    throw error;
  }
}

export const notifyOrderCreated = onDocumentCreated(
  { document: 'commandes/{orderId}', region: 'europe-west1' },
  async (event) => {
    const order = event.data?.data();
    const payload = orderCreatedNotification(order);
    if (payload) {
      await createNotification(order.studentId, `commande-${event.params.orderId}`, payload);
    }
  },
);

export const notifyOrderStatusChanged = onDocumentUpdated(
  { document: 'commandes/{orderId}', region: 'europe-west1' },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || before.statut === after.statut) return;
    const payload = orderStatusNotification(after, after.statut);
    if (payload) {
      await createNotification(
        after.studentId,
        `commande-${event.params.orderId}-${after.statut}`,
        payload,
      );
    }
  },
);

export const notifyRechargeCreated = onDocumentCreated(
  { document: 'recharges/{rechargeId}', region: 'europe-west1' },
  async (event) => {
    const recharge = event.data?.data();
    const payload = rechargeNotification(
      recharge ? { ...recharge, id: event.params.rechargeId } : null,
    );
    if (payload) {
      await createNotification(
        recharge.studentId,
        `recharge-${event.params.rechargeId}`,
        payload,
      );
    }
  },
);
