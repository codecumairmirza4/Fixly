/**
 * Import function triggers from their respective submodules:
 *
 * import {onCall} from "firebase-functions/v2/https";
 * import {onDocumentWritten} from "firebase-functions/v2/firestore";
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

import {setGlobalOptions} from "firebase-functions";
// import {onRequest} from "firebase-functions/https";
// import * as logger from "firebase-functions/logger";

// Start writing functions
// https://firebase.google.com/docs/functions/typescript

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
setGlobalOptions({maxInstances: 10});

// export const helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });

import {initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore} from "firebase-admin/firestore";
import {onRequest} from "firebase-functions/v2/https";

initializeApp();

export const professionalDirectory = onRequest(async (req, res) => {
  res.set("Cache-Control", "private, no-store");
  if (req.method !== "GET") {
    res.sendStatus(405);
    return;
  }
  const token = req.get("Authorization")?.match(/^Bearer (\S+)$/)?.[1];
  if (!token) {
    res.sendStatus(401);
    return;
  }
  const identity = await getAuth().verifyIdToken(token).catch(() => null);
  if (!identity) {
    res.sendStatus(401);
    return;
  }
  const db = getFirestore();
  const customer = db.collection("users").doc(identity.uid);
  const user = await customer.get();
  if (user.get("role") !== "customer" ||
      user.get("profileCompleted") !== true) {
    res.sendStatus(403);
    return;
  }
  const profiles = db.collection("technician_profiles");
  const fields = ["fullName", "serviceCategories", "experienceRange",
    "cities", "serviceAreas", "profilePhotoUrl", "onboardingCompleted"];
  const [featured, saved] = await Promise.all([
    profiles.where("onboardingCompleted", "==", true)
      .select(...fields).limit(5).get(),
    customer.collection("saved_professionals").select().get(),
  ]);
  const docs: FirebaseFirestore.DocumentSnapshot[] = [...featured.docs];
  const ids = saved.docs.map((doc) => doc.id);
  const missing = ids.filter((id) => !featured.docs.some((d) => d.id === id));
  for (let i = 0; i < missing.length; i += 100) {
    const refs = missing.slice(i, i + 100).map((id) => profiles.doc(id));
    docs.push(...await db.getAll(...refs, {fieldMask: fields}));
  }
  const cards = docs.filter((doc) => doc.exists &&
    doc.get("onboardingCompleted") === true && doc.id !== identity.uid)
    .map((doc) => {
      const data = doc.data() || {};
      const strings = (value: unknown) => Array.isArray(value) ?
        value.filter((item) => typeof item === "string") : [];
      return {
        userId: doc.id,
        fullName: typeof data.fullName === "string" ? data.fullName : "",
        experienceRange: typeof data.experienceRange === "string" ?
          data.experienceRange : "",
        serviceCategories: strings(data.serviceCategories),
        cities: strings(data.cities),
        serviceAreas: strings(data.serviceAreas),
        profilePhotoUrl: typeof data.profilePhotoUrl === "string" &&
          data.profilePhotoUrl.startsWith("https://") ?
          data.profilePhotoUrl : null,
      };
    });
  res.json({cards, featured: featured.docs.map((d) => d.id), saved: ids});
});
