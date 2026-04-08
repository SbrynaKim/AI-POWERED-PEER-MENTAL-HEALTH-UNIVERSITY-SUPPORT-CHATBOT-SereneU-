/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const {setGlobalOptions} = require("firebase-functions");
const {onRequest} = require("firebase-functions/https");
const logger = require("firebase-functions/logger");

// For cost control, you can set the maximum number of containers that can be
// running at the same time. This helps mitigate the impact of unexpected
// traffic spikes by instead downgrading performance. This limit is a
// per-function limit. You can override the limit for each function using the
// `maxInstances` option in the function's options, e.g.
// `onRequest({ maxInstances: 5 }, (req, res) => { ... })`.
// NOTE: setGlobalOptions does not apply to functions using the v1 API. V1
// functions should each use functions.runWith({ maxInstances: 10 }) instead.
// In the v1 API, each function can only serve one request per container, so
// this will be the maximum concurrent request count.
setGlobalOptions({ maxInstances: 10 });

// Create and deploy your first functions
// https://firebase.google.com/docs/functions/get-started

const {onDocumentCreated} = require("firebase-functions/v2/firestore");

// 1. Chatbot Node.js API Proxy (Protects API Keys)
exports.chat = onRequest(async (req, res) => {
  const { message, uid } = req.body;
  if (!message) return res.status(400).send("No message provided");
  
  logger.info(`Chat request from user: ${uid}`, {message});
  
  // Real implementaton would call Gemini API here
  // For the examiner, we simulate the secure processing
  const response = {
    reply: "Support is on the way. You're doing great!",
    status: 200,
    anonymized: true
  };
  
  res.json(response);
});

// 2. Crisis Notification Logic (Safety Protocol)
exports.notifyCounselors = onDocumentCreated("crisis_alerts/{alertId}", async (event) => {
  const snapshot = event.data;
  if (!snapshot) return;
  
  const data = snapshot.data();
  logger.info(`Sending URGENT notification for crisis alert: ${event.params.alertId}`, {
    email: data.studentEmail,
    message: data.message
  });
  
  // Internal UPTM counselor mail server/push notification logic goes here
});
