// Booking rules. Run only via firebase emulators:exec --project demo-fixly.
const assert = require("node:assert/strict");
const project = "demo-fixly";
assert.equal(process.env.GCLOUD_PROJECT, project);
const {FIRESTORE_EMULATOR_HOST: store, FIREBASE_AUTH_EMULATOR_HOST: auth} = process.env;
assert.match(store, /^127\.0\.0\.1:\d+$/);
assert.match(auth, /^127\.0\.0\.1:\d+$/);
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const db = getFirestore(initializeApp({projectId: project}));
const docs = "projects/demo-fixly/databases/(default)/documents";
const root = "http://"+store+"/v1/"+docs;
const HOUR = 3600000;
const NOW = Symbol("server time");
const GONE = Symbol("deleted field");
const from = ms => new Date(Date.now()+ms);

async function call(url, token, method = "GET", body) {
  const response = await fetch(url, {method, headers: {"Content-Type": "application/json",
    ...(token ? {Authorization: "Bearer "+token} : {})}, body: JSON.stringify(body)});
  return {status: response.status, body: await response.json()};
}
async function account(role) {
  const {body} = await call("http://"+auth+"/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo",
    null, "POST", {returnSecureToken: true});
  await db.doc("users/"+body.localId).set({role, profileCompleted: true});
  return {id: body.localId, token: body.idToken};
}
function encode(v) {
  if (v === null) return {nullValue: null};
  if (v instanceof Date) return {timestampValue: v.toISOString()};
  if (Array.isArray(v)) return {arrayValue: {values: v.map(encode)}};
  if (typeof v === "object") return {mapValue: {fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, encode(x)]))}};
  if (typeof v === "number") return Number.isInteger(v) ? {integerValue: String(v)} : {doubleValue: v};
  return {stringValue: v};
}

let count = 0;
async function run() {
  const customer = await account("customer");
  const tech = await account("technician");
  const stranger = await account("technician");
  const quote = {technicianId: tech.id, name: "Test", labour: 500, materials: 0, inspection: 0, status: "accepted"};
  const base = {customerId: customer.id, technicianId: tech.id, quote, serviceId: "home_cleaning",
    preferredAt: null, createdAt: new Date(), status: "confirmed"};

  async function booking(extra = {}) {
    const job = "users/"+customer.id+"/service_requests/job"+(++count);
    await db.doc(job).set({status: "booked", technicianId: tech.id});
    await db.doc(job+"/private/address").set({house: "1"});
    await db.doc(job+"/bookings/confirmed").set({...base, ...extra});
    return job;
  }
  // One change with a server-stamped updatedAt, as the app sends it.
  async function change(job, actor, fields, stamp = true) {
    const set = Object.entries(fields).filter(([, v]) => v !== NOW && v !== GONE);
    const times = Object.entries(fields).filter(([, v]) => v === NOW).map(([k]) => k);
    if (stamp) times.push("updatedAt");
    return (await call(root+":commit", actor.token, "POST", {writes: [{
      update: {name: docs+"/"+job+"/bookings/confirmed", fields: Object.fromEntries(set.map(([k, v]) => [k, encode(v)]))},
      updateMask: {fieldPaths: Object.entries(fields).filter(([, v]) => v !== NOW).map(([k]) => k)},
      currentDocument: {exists: true},
      ...(times.length ? {updateTransforms: times.map(fieldPath => ({fieldPath, setToServerValue: "REQUEST_TIME"}))} : {}),
    }]})).status;
  }
  const ok = async (label, ...args) => assert.equal(await change(...args), 200, label);
  const no = async (label, ...args) => assert.equal(await change(...args), 403, label);
  const read = async (path, actor) => (await call(root+"/"+path, actor && actor.token)).status;

  // Agreeing and changing the time.
  const at = from(HOUR);
  const byTech = {by: "technician", at};
  let job = await booking();
  await no("stranger proposes", job, stranger, {proposal: byTech});
  await no("forged proposer", job, customer, {proposal: byTech});
  await no("past time", job, tech, {proposal: {by: "technician", at: from(-HOUR)}});
  await no("too far ahead", job, tech, {proposal: {by: "technician", at: from(200*24*HOUR)}});
  await no("missing update time", job, tech, {proposal: byTech}, false);
  await no("changed price", job, tech, {proposal: byTech, quote: {...quote, labour: 9000}});
  await no("start without a time", job, tech, {status: "in_progress", startedAt: NOW});
  await no("set time alone", job, tech, {appointmentAt: at});
  await ok("propose", job, tech, {proposal: byTech});
  await no("accept own time", job, tech, {appointmentAt: at, proposal: GONE});
  await no("accept another time", job, customer, {appointmentAt: from(2*HOUR), proposal: GONE});
  await no("start while proposed", job, tech, {status: "in_progress", startedAt: NOW});
  await ok("accept time", job, customer, {appointmentAt: at, proposal: GONE});
  await ok("reschedule", job, customer, {proposal: {by: "customer", at: from(3*HOUR)}});
  await ok("decline", job, tech, {proposal: GONE});
  assert.equal((await db.doc(job+"/bookings/confirmed").get()).data().appointmentAt.toMillis(), at.getTime());
  await no("customer starts", job, customer, {status: "in_progress", startedAt: NOW});
  await no("skip to completed", job, customer, {status: "completed", completedAt: NOW});
  await ok("start", job, tech, {status: "in_progress", startedAt: NOW});
  await no("reschedule after start", job, tech, {proposal: byTech});

  // Extra work needs the customer's approval at the price shown.
  const extra = {amount: 200, note: "Balcony"};
  await no("customer adds extra", job, customer, {extra});
  await no("free extra", job, tech, {extra: {amount: 0, note: "Balcony"}});
  await no("decimal extra", job, tech, {extra: {amount: 1.5, note: "Balcony"}});
  await no("add approved extra", job, tech, {extras: [extra]});
  await ok("request extra", job, tech, {extra});
  await no("raise pending extra", job, tech, {extra: {...extra, amount: 900}});
  await no("technician approves", job, tech, {extras: [extra], extra: GONE});
  await no("different price", job, customer, {extras: [{...extra, amount: 1}], extra: GONE});
  await no("finish with extra pending", job, tech, {status: "finished", finishedAt: NOW, issue: GONE});
  await ok("approve", job, customer, {extras: [extra], extra: GONE});
  await ok("second request", job, tech, {extra});
  await no("erase approved extra", job, customer, {extras: [], extra: GONE});
  await no("approve without keeping the first", job, customer, {extras: [{...extra, amount: 1}, extra], extra: GONE});
  await ok("decline extra", job, customer, {extra: GONE});

  // Finishing, reporting a problem and completing.
  await no("customer finishes", job, customer, {status: "finished", finishedAt: NOW, issue: GONE});
  await ok("finish", job, tech, {status: "finished", finishedAt: NOW, issue: GONE});
  await no("technician completes early", job, tech, {status: "completed", completedAt: NOW});
  await no("cancel when finished", job, customer, {status: "cancelled", cancelledAt: NOW, cancellation: {by: "customer", reason: "x"}});
  await no("blank issue", job, customer, {status: "in_progress", issue: " ", finishedAt: GONE});
  await ok("report issue", job, customer, {status: "in_progress", issue: "Sink missed", finishedAt: GONE});
  await ok("finish again", job, tech, {status: "finished", finishedAt: NOW, issue: GONE});
  assert.equal(await read(job+"/private/address", tech), 200);
  await ok("complete", job, customer, {status: "completed", completedAt: NOW});
  await no("reopen completed", job, customer, {status: "in_progress", issue: "Again", finishedAt: GONE});
  assert.equal(await read(job+"/private/address", tech), 403);
  assert.equal(await read(job+"/private/address", customer), 200);
  assert.equal(await read(job+"/bookings/confirmed", tech), 200);
  assert.equal(await read(job+"/bookings/confirmed", stranger), 403);
  console.log("Scheduling, extra work and completion passed");

  // Time limits.
  job = await booking({appointmentAt: from(3*HOUR)});
  await no("start too early", job, tech, {status: "in_progress", startedAt: NOW});
  job = await booking({proposal: {by: "technician", at: from(-HOUR)}});
  await no("accept expired time", job, customer, {appointmentAt: from(-HOUR), proposal: GONE});
  job = await booking({status: "finished", finishedAt: from(-8*24*HOUR)});
  await ok("technician closes after a week", job, tech, {status: "completed", completedAt: NOW});
  job = await booking({status: "in_progress", extras: Array(10).fill(extra)});
  await no("eleventh extra", job, tech, {extra});

  // Cancellation.
  const cancel = by => ({status: "cancelled", cancelledAt: NOW, cancellation: {by, reason: "Changed plans"}, proposal: GONE, extra: GONE});
  job = await booking({proposal: byTech});
  await no("stranger cancels", job, stranger, cancel("technician"));
  await no("forged canceller", job, tech, cancel("customer"));
  await no("no reason", job, tech, {...cancel("technician"), cancellation: {by: "technician", reason: ""}});
  await no("proposal left", job, tech, {status: "cancelled", cancelledAt: NOW, cancellation: {by: "technician", reason: "x"}});
  await ok("technician cancels", job, tech, cancel("technician"));
  assert.equal(await read(job+"/private/address", tech), 403);
  await no("change cancelled", job, customer, {proposal: {by: "customer", at}});
  job = await booking({status: "in_progress", extra});
  await ok("customer cancels in progress", job, customer, cancel("customer"));
  const race = await booking({proposal: byTech});
  const results = await Promise.all([change(race, customer, {appointmentAt: at, proposal: GONE}), change(race, tech, cancel("technician"))]);
  const after = (await db.doc(race+"/bookings/confirmed").get()).data();
  assert(results.includes(200));
  assert(after.status !== "cancelled" || !after.proposal);
  assert.equal((await call(root+"/"+race+"/bookings/confirmed", customer.token, "DELETE")).status, 403);
  console.log("Time limits, cancellation and address access passed");

  // Each side lists only its own bookings.
  const list = async (actor, field, id) => {
    const {status, body} = await call(root+":runQuery", actor.token, "POST", {structuredQuery: {
      from: [{collectionId: "bookings", allDescendants: true}],
      where: {fieldFilter: {field: {fieldPath: field}, op: "EQUAL", value: encode(id)}},
      orderBy: [{field: {fieldPath: "createdAt"}, direction: "DESCENDING"}], limit: 20}});
    return status === 200 ? body.filter(row => row.document).length : status;
  };
  assert.equal(await list(customer, "customerId", customer.id), count);
  assert.equal(await list(tech, "technicianId", tech.id), count);
  assert.equal(await list(stranger, "technicianId", tech.id), 403);
  assert.equal(await list(stranger, "customerId", customer.id), 403);
  console.log("Booking lists passed");
}
run().catch(error => {console.error(error); process.exitCode = 1;}).finally(() => db.terminate());
