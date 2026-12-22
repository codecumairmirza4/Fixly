// Test accounts for the local emulators. Run through tool/emulators.sh.
const assert = require("node:assert/strict");
assert.equal(process.env.GCLOUD_PROJECT, "demo-fixly");
assert.equal(process.env.FIRESTORE_EMULATOR_HOST, "127.0.0.1:8080");
assert.equal(process.env.FIREBASE_AUTH_EMULATOR_HOST, "127.0.0.1:9099");
const {initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const app = initializeApp({projectId: "demo-fixly"});
const db = getFirestore(app);
const password = "fixly123";

async function account(email, fullName, role) {
  const {uid} = await getAuth(app).createUser({email, password, displayName: fullName});
  const now = FieldValue.serverTimestamp();
  await db.doc("users/"+uid).set({fullName, email, role, profileCompleted: true, createdAt: now, updatedAt: now});
  if (role !== "technician") return;
  const card = {fullName, experienceRange: "3-5 years", serviceCategories: ["Home Cleaning", "Plumbing"],
    cities: ["Islamabad"], serviceAreas: ["v1:"+JSON.stringify(["Islamabad", "E-11", "", ""])], profilePhotoUrl: null};
  await db.doc("technician_profiles/"+uid).set({...card, userId: uid, phoneNumber: "03000000000",
    bio: "Local test account", onboardingCompleted: true, createdAt: now, updatedAt: now,
    availability: {startTime: "08:00", endTime: "20:00",
      workingDays: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]}});
  await db.doc("public_technicians/"+uid).set(card);
}

(async () => {
  await account("customer@fixly.test", "Test Customer", "customer");
  await account("tech1@fixly.test", "Test Technician One", "technician");
  await account("tech2@fixly.test", "Test Technician Two", "technician");
  console.log("Ready: customer@fixly.test, tech1@fixly.test, tech2@fixly.test. Password "+password);
})().catch(error => {console.error(error); process.exitCode = 1;}).finally(() => db.terminate());
