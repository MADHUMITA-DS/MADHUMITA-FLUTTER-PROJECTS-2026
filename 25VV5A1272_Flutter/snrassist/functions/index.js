// Server-side push for the snrassist companion app.
//
// When an emergency_alert document is created, this function immediately
// delivers a local-notification-equivalent push to every linked caregiver's
// device token. The in-app Firestore listener already reacts when the app is
// open; this covers the "displayed in the tray / killed" cases that on-device
// code cannot handle.
//
// Deploy (from this folder, authenticated with `firebase login`):
//   npm install
//   firebase deploy --only functions
"use strict";

const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

const ALERT_LABELS = {
  sos_tap: "SOS from your senior",
  voice_message: "New voice message",
  low_battery: "Low battery",
  med_missed: "Medicine missed",
};

exports.notifyCaregiversOnAlert = onDocumentCreated(
  {
    document: "emergency_alerts/{alertId}",
    region: "asia-south1",
  },
  async (event) => {
    const alert = event.data?.data() ?? {};
    const caregiverIds = alert.caregiverIds ?? [];
    if (caregiverIds.length === 0) return null;

    const db = getFirestore();
    const tokens = [];
    await Promise.all(
      caregiverIds.map(async (uid) => {
        try {
          const doc = await db.collection("users").doc(uid).get();
          const token = doc.data()?.fcmToken;
          if (token) tokens.push(token);
        } catch (_) {
          // A missing/unreadable caregiver profile is not fatal.
        }
      }),
    );
    if (tokens.length === 0) return null;

    const type = alert.type ?? "sos_tap";
    const body =
      type === "med_missed"
        ? "A scheduled dose was not taken on time."
        : "Tap to open the alert.";

    const response = await getMessaging().sendMulticast({
      notification: { title: ALERT_LABELS[type] ?? "New alert", body },
      data: { payload: type },
      tokens,
    });

    console.log(
      `[push] ${type} -> ${response.successCount} delivered, ` +
        `${response.failureCount} failed`,
    );
    return null;
  },
);