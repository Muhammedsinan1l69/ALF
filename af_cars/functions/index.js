/**
 * ALF Cars - Cloud backend (Firebase Functions).
 *
 * Local-first app (Hive) that pushes/pulls Firestore for multi-device sync.
 * This backend handles admin claims and smart-match alerts.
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
  message: "ALF Cars backend is live.",
  timestamp: Date.now(),
}));

/**
 * Grants the admin custom claim on first sign-in.
 * The app sends the registered admin phone number; the claim is only
 * granted when it matches the phone stored in /settings/app.
 */
exports.claimAdmin = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");

  const phone = String(request.data?.phone || "").trim();
  if (!phone) throw new HttpsError("invalid-argument", "Phone number required.");

  const settingsSnap = await getFirestore().collection("settings").doc("app").get();
  const adminPhone = String(settingsSnap.data()?.adminPhone || "").trim();
  if (adminPhone !== phone) {
    throw new HttpsError("permission-denied", "Phone is not the registered admin.");
  }

  await getAuth().setCustomUserClaims(uid, { admin: true });
  return { ok: true };
});

/**
 * Saves a vehicle to Firestore after it is created locally.
 * Enables multi-device live sync.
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
