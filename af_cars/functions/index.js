/**
 * AF Cars - Cloud backend (Firebase Functions).
 *
 * Current stage: local-first app (Hive) with a sync placeholder. This
 * skeleton wires the backend so Phase 2 sync can push/pull Firestore.
 */
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");

initializeApp();

/**
 * Health check - confirms the backend is reachable.
 */
exports.hello = onCall(() => ({
  service: "af-cars-backend",
  message: "AF Cars backend is live.",
  timestamp: Date.now(),
}));

/**
 * Grants the admin custom claim on first sign-in.
 * Call from the app after PIN unlock: httpsCallable("claimAdmin")
 */
exports.claimAdmin = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");

  // TODO: verify against the admin phone number stored in /settings.
  await getAuth().setCustomUserClaims(uid, { admin: true });
  return { ok: true };
});

/**
 * Saves a vehicle to Firestore after it is created locally.
 * Enables multi-device live sync in Phase 2.
 */
exports.onVehicleCreated = onDocumentCreated(
  "vehicles/{vehicleId}",
  async (event) => {
    const vehicle = event.data?.data();
    if (!vehicle) return;

    // Smart-match alert: when a new vehicle matches an open lead, write an
    // alert doc so every salesman tablet shows it in real time.
    const leads = await getFirestore()
      .collection("leads")
      .where("status", "in", ["newLead", "contacted"])
      .get();

    const batch = getFirestore().batch();
    for (const doc of leads.docs) {
      const lead = doc.data();
      if (matchesInterest(lead, vehicle)) {
        batch.set(
          getFirestore()
            .collection("alerts")
            .doc(`${doc.id}|${event.params.vehicleId}`),
          {
            leadId: doc.id,
            vehicleId: event.params.vehicleId,
            createdAt: new Date(),
            acknowledged: false,
          },
          { merge: true }
        );
      }
    }
    await batch.commit();
  }
);

function matchesInterest(lead, vehicle) {
  const interest = String(lead.vehicleOfInterest || "").toLowerCase();
  if (!interest) return false;
  const title = `${vehicle.brand || ""} ${vehicle.model || ""} ${vehicle.year || ""}`.toLowerCase();
  return title.includes(interest) || interest.includes(title.trim());
}
