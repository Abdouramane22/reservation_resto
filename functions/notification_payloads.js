export function orderCreatedNotification(order) {
  if (!order?.studentId || !order?.ticketId) return null;
  return {
    title: 'Commande confirmée',
    body: `Votre ticket ${order.reference ?? ''} est disponible pour ${order.nomPlat ?? 'votre repas'}.`,
    category: 'order',
    destinationType: 'ticket',
    destinationId: order.ticketId,
  };
}

export function orderStatusNotification(order, status) {
  if (!order?.studentId) return null;
  const messages = {
    servie: {
      title: 'Repas retiré',
      body: `Le retrait de votre commande ${order.reference ?? ''} est confirmé.`,
    },
    annulee: {
      title: 'Commande annulée',
      body: `Votre commande ${order.reference ?? ''} a été annulée.`,
    },
  };
  const message = messages[status];
  if (!message) return null;
  return {
    ...message,
    category: 'order',
    destinationType: 'ticket',
    destinationId: order.ticketId ?? null,
  };
}

export function rechargeNotification(recharge) {
  if (!recharge?.studentId || !Number.isSafeInteger(recharge.montant)) return null;
  return {
    title: 'Solde rechargé',
    body: `Votre compte a été crédité de ${recharge.montant} FCFA.`,
    category: 'recharge',
    destinationType: 'recharges',
    destinationId: recharge.id ?? null,
  };
}
