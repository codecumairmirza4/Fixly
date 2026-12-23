// Run only via firebase emulators:exec --project demo-fixly.
const assert = require("node:assert/strict");
const project = "demo-fixly";
assert.equal(process.env.GCLOUD_PROJECT, project);
const {FIRESTORE_EMULATOR_HOST: store, FIREBASE_AUTH_EMULATOR_HOST: auth} = process.env;
assert.match(store, /^127\.0\.0\.1:\d+$/);
assert.match(auth, /^127\.0\.0\.1:\d+$/);
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const db = getFirestore(initializeApp({projectId: project}));
const root = "http://"+store+"/v1/projects/demo-fixly/databases/(default)/documents";
const directory = root+"/public_technicians";

async function call(url, token, status, method="GET", body) {
  const response = await fetch(url, {method, headers: {
    "Content-Type": "application/json",
    ...(token ? {Authorization: "Bearer "+token} : {}),
  }, body: JSON.stringify(body)});
  assert.equal(response.status,status,method+" "+url+" returned "+response.status);
  return response;
}

async function account(role) {
  const r = await call("http://"+auth+"/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo",
    null,200,"POST",{returnSecureToken:true});
  const {localId:id,idToken:token} = await r.json();
  await db.doc("users/"+id).set({role,profileCompleted:true});
  return {id,token};
}

async function run() {
  const a = await account("customer");
  const b = await account("customer");
  const tech = await account("technician");
  const card = {fullName:"Test",experienceRange:"1 year",serviceCategories:["Test"],
    cities:["Test"],serviceAreas:[],profilePhotoUrl:null};
  const profile = {...card,availability:{workingDays:[],startTime:"9",endTime:"5"},
    createdAt:new Date(),fullName:"Test",phoneNumber:"PRIVATE",bio:"PRIVATE",
    onboardingCompleted:true,serviceCategories:["Test"]};
  for (const id of ["a","b","c","d","e","z",tech.id,"unfinished"]) {
    await db.doc("users/"+id).set({role:"technician",profileCompleted:true});
    await db.doc("technician_profiles/"+id).set({...profile,userId:id,
      onboardingCompleted:id!=="unfinished" && id!==tech.id});
    if(id!=="unfinished" && id!==tech.id) await db.doc("public_technicians/"+id).set(card);
  }
  const path = "users/"+a.id+"/saved_professionals/";
  const save = (id,token,status)=>call(root+":commit",token,status,"POST",{
    writes:[{update:{name:"projects/demo-fixly/databases/(default)/documents/"+path+id,
      fields:{technicianId:{stringValue:id}}},
    updateTransforms:[{fieldPath:"savedAt",setToServerValue:"REQUEST_TIME"}]}],
  });
  const fields = {fullName:{stringValue:"Test"},experienceRange:{stringValue:"1 year"},
    serviceCategories:{arrayValue:{values:[{stringValue:"Test"}]}},
    cities:{arrayValue:{values:[{stringValue:"Test"}]}},
    serviceAreas:{arrayValue:{}},profilePhotoUrl:{nullValue:null}};
  const listing = directory+"/"+tech.id;
  await call(directory,null,403);
  await call(directory,tech.token,403);
  await call(listing,tech.token,403,"PATCH",{fields});
  const prefix = "projects/demo-fixly/databases/(default)/documents/";
  await call(root+":commit",tech.token,200,"POST",{writes:[
    {update:{name:prefix+"technician_profiles/"+tech.id,
      fields:{onboardingCompleted:{booleanValue:true}}},
      updateMask:{fieldPaths:["onboardingCompleted"]},
      updateTransforms:[{fieldPath:"updatedAt",setToServerValue:"REQUEST_TIME"}]},
    {update:{name:prefix+"public_technicians/"+tech.id,fields}},
  ]});
  await call(listing,a.token,403,"PATCH",{fields});
  await call(listing,tech.token,403,"PATCH",{fields:{...fields,phoneNumber:{stringValue:"PRIVATE"}}});
  await call(listing,tech.token,403,"PATCH",{fields:{...fields,fullName:{stringValue:"other"}}});
  await db.doc("public_technicians/"+tech.id).delete();
  await call(listing,tech.token,200,"PATCH",{fields});
  const result = await (await call(directory+"?pageSize=5",a.token,200)).json();
  assert.equal(result.documents.length,5);
  assert(!JSON.stringify(result).includes("PRIVATE"));
  await call(root+"/technician_profiles/"+tech.id,a.token,403);
  await call(root+"/technician_profiles/"+tech.id,tech.token,200);
  await save("unfinished",a.token,403);
  await save("missing",a.token,403);
  await save("z",b.token,403);
  await save("z",a.token,200);
  await call(root+"/"+path+"z",b.token,403);
  await call(root+"/"+path+"z",a.token,200);
  await call(root+"/"+path+"z",b.token,403,"DELETE");
  await call(directory+"/z",a.token,200);
  await call(root+"/"+path+"z",a.token,200,"DELETE");
  await call(root+"/"+path+"z",a.token,404);
  const addressFields={house:{stringValue:"12"},street:{stringValue:"Road 2"},
    landmark:{stringValue:""},pin:{nullValue:null}};
  const expiresAt={timestampValue:new Date(Date.now()+86400000).toISOString()};
  const boardPath="request_boards/home_cleaning/cities/Islamabad/jobs/";
  const requestFields={expiresAt,serviceId:{stringValue:"home_cleaning"},status:{stringValue:"open"},
    city:{stringValue:"Islamabad"},area:{stringValue:"E11"},district:{stringValue:""},
    region:{stringValue:""},details:{stringValue:"Clean the kitchen"},preferredAt:{nullValue:null}};
  const submit=(user,owner,id,status,extra={},address=addressFields,part="both")=>{
    const name=prefix+"users/"+owner.id+"/service_requests/"+id;
    const writes=[{update:{name,fields:{...requestFields,...extra}},
      updateTransforms:[{fieldPath:"createdAt",setToServerValue:"REQUEST_TIME"}]},
      {update:{name:name+"/private/address",fields:address}}];
    const {details,area,district,region,preferredAt}=requestFields;
    writes.push({update:{name:prefix+boardPath+id,fields:{ownerId:{stringValue:owner.id},details,area,district,region,preferredAt,expiresAt}}});
    return call(root+":commit",user.token,status,"POST",{writes:part==="both"?writes:part==="noBoard"?writes.slice(0,2):[writes[part]]});
  };
  // Older builds can still create a private request before opting into discovery.
  await submit(a,a,"legacy",200,{expiresAt:undefined},addressFields,"noBoard");
  await call(root+":commit",a.token,200,"POST",{writes:[
    {update:{name:prefix+"users/"+a.id+"/service_requests/legacy",fields:{expiresAt}},updateMask:{fieldPaths:["expiresAt"]}},
    {update:{name:prefix+boardPath+"legacy",fields:{
      ownerId:{stringValue:a.id},details:requestFields.details,area:requestFields.area,district:requestFields.district,
      region:requestFields.region,preferredAt:requestFields.preferredAt,expiresAt}}}
  ]});
  await db.doc(boardPath+"legacy").update({expiresAt:new Date(0)});
  await submit(tech,tech,"role",403);
  await submit(b,a,"forged",403);
  await submit(a,a,"orphan",403,{},addressFields,1);
  await submit(a,a,"missing",403,{},addressFields,0);
  await submit(a,a,"invalid",403,{serviceId:{stringValue:"unknown"}});
  await submit(a,a,"leak",403,{house:addressFields.house});
  await submit(a,a,"expired",403,{preferredAt:{timestampValue:"2020-01-01T00:00:00Z"}});
  await submit(a,a,"empty",403,{}, {...addressFields,house:{stringValue:"  "}});
  await submit(a,a,"unlisted",403,{},addressFields,"noBoard");
  await submit(a,a,"first",200);
  await submit(a,a,"first",403);
  const request=root+"/users/"+a.id+"/service_requests/first";
  for(const url of [request,request+"/private/address"]){
    await call(url,a.token,200);
    await call(url,b.token,403);
    await call(url,tech.token,403);
    await call(url,null,403);
  }
  console.log("Request ownership, atomic creation, duplicates and address isolation passed");
  const workshop = {stringValue:"Test Workshop"};
  const availability = {mapValue:{fields:{
    workingDays:{arrayValue:{values:[{stringValue:"Monday"}]}},
    startTime:{stringValue:"09:00"},endTime:{stringValue:"17:00"},
    exceptions:{mapValue:{fields:{"2027-01-01":{stringValue:"closed"}}}}
  }}};
  const change = (token,status,businessName) => call(root+":commit",token,status,"POST",{writes:[
    {update:{name:prefix+"technician_profiles/"+tech.id,fields:{businessName,availability}},
     updateMask:{fieldPaths:["businessName","availability"]},
     updateTransforms:[{fieldPath:"updatedAt",setToServerValue:"REQUEST_TIME"}]},
    {update:{name:prefix+"public_technicians/"+tech.id,fields:{...fields,businessName}}}
  ]});
  await change(a.token,403,workshop);
  await change(tech.token,403,{stringValue:"X".repeat(81)});
  await change(tech.token,200,workshop);
  const saved=await (await call(root+"/technician_profiles/"+tech.id,tech.token,200)).json();
  assert.deepEqual(saved.fields.availability,availability);
  const cardAfter=await (await call(listing,a.token,200)).json();
  assert.deepEqual(cardAfter.fields.businessName,workshop);
  assert(!cardAfter.fields.availability);
  const portfolio=root+"/technician_portfolios/"+tech.id;
  const photo={first:{stringValue:"data:image/jpeg;base64,YWJj"}};
  await call(portfolio,a.token,403,"PATCH",{fields:photo});
  await call(portfolio,tech.token,403,"PATCH",{fields:{first:{stringValue:"invalid"}}});
  await call(portfolio,tech.token,200,"PATCH",{fields:photo});
  await call(portfolio,null,403);
  await call(portfolio,a.token,200);
  await call(portfolio,tech.token,200,"PATCH",{fields:{}});
  const board=root+"/"+boardPath+"first";
  await call(board,tech.token,403);
  const tdoc=db.doc("technician_profiles/"+tech.id);
  await tdoc.update({cities:["Islamabad"]});
  await call(board,tech.token,403);
  await tdoc.update({serviceCategories:["Home Cleaning"]});
  await call(board,a.token,403);
  const preview=await (await call(board,tech.token,200)).json();
  assert(!preview.fields.house&&!preview.fields.street&&!preview.fields.pin);
  const find=()=>call(root+"/request_boards/home_cleaning/cities/Islamabad:runQuery",tech.token,200,"POST",{
    structuredQuery:{from:[{collectionId:"jobs"}],where:{fieldFilter:{field:{fieldPath:"expiresAt"},op:"GREATER_THAN",value:{timestampValue:new Date(Date.now()+60000).toISOString()}}},limit:20}});
  assert((await (await find()).json()).some(row=>row.document));
  await call(request+"/private/address",tech.token,403);
  const cancel=(token,status,remove=true)=>call(root+":commit",token,status,"POST",{writes:[
   {update:{name:prefix+"users/"+a.id+"/service_requests/first",fields:{status:{stringValue:"cancelled"}}},
     updateMask:{fieldPaths:["status"]},updateTransforms:[{fieldPath:"cancelledAt",setToServerValue:"REQUEST_TIME"}]},
   ...(remove?[{delete:prefix+boardPath+"first"}]:[])]});
  await cancel(b.token,403);
  await cancel(a.token,403,false);
  await cancel(a.token,200);
  await cancel(a.token,403,false);
  assert(!(await (await find()).json()).some(row=>row.document));
  await submit(a,a,"second",200);
  await db.doc(boardPath+"second").update({expiresAt:new Date(0)});
  await call(root+"/"+boardPath+"second",tech.token,403);
  const other=await account("technician");
  await db.doc("technician_profiles/"+other.id).set({...profile,userId:other.id,cities:["Islamabad"],serviceCategories:["Home Cleaning"]});
  await submit(a,a,"market",200);
  const pathQ="users/"+a.id+"/service_requests/market";
  const offer=t=>pathQ+"/request_quotes/"+t.id;
  const quote=t=>({technicianId:{stringValue:t.id},name:{stringValue:"Test"},serviceId:requestFields.serviceId,
    city:requestFields.city,labour:{integerValue:"500"},materials:{integerValue:"100"},
    inspection:{integerValue:"0"},scope:{stringValue:"Cleaning"},duration:{stringValue:"2 hours"},
    status:{stringValue:"active"},expiresAt});
  const commit=(token,writes,status)=>call(root+":commit",token,status,"POST",{writes});
  const send=(t,status,extra={})=>commit(t.token,[{update:{name:prefix+offer(t),fields:{...quote(t),...extra}},
    updateTransforms:[{fieldPath:"updatedAt",setToServerValue:"REQUEST_TIME"}]}],status);
  await send(b,403);
  await send(tech,403,{materials:{integerValue:"-1"}});
  await send(tech,403,{expiresAt:{timestampValue:"2020-01-01T00:00:00Z"}});
  await send(tech,200);
  await send(tech,200,{inspection:{integerValue:"50"}});
  await send(other,200);
  await call(root+"/"+offer(other),tech.token,403);
  await call(root+"/"+pathQ+"/request_quotes",a.token,200);
  await call(root+"/"+pathQ+"/request_quotes",tech.token,403);
  await call(root+"/"+pathQ+"/private/address",tech.token,403);
  const quoteHistory=(actor,id,status)=>call(root+":runQuery",actor.token,status,"POST",{
    structuredQuery:{from:[{collectionId:"request_quotes",allDescendants:true}],
      where:{fieldFilter:{field:{fieldPath:"technicianId"},op:"EQUAL",value:{stringValue:id}}},limit:20}});
  await quoteHistory(other,tech.id,403);
  const mine=await (await quoteHistory(tech,tech.id,200)).json();
  assert.equal(mine.filter(row=>row.document).length,1);
  await call(root+"/"+pathQ,tech.token,200);
  await call(root+"/"+pathQ+"/private/address",other.token,403);
  const bookingPath=pathQ+"/bookings/confirmed";
  const accept=async t=>{
    const fields=(await (await call(root+"/"+offer(t),a.token,200)).json()).fields;
    const accepted={...fields,status:{stringValue:"accepted"}};
    return [
      {update:{name:prefix+pathQ,fields:{technicianId:fields.technicianId,status:{stringValue:"booked"}}},
        updateMask:{fieldPaths:["status","technicianId"]},updateTransforms:[{fieldPath:"acceptedAt",setToServerValue:"REQUEST_TIME"}]},
      {update:{name:prefix+offer(t),fields:accepted}},
      {update:{name:prefix+bookingPath,fields:{status:{stringValue:"confirmed"},customerId:{stringValue:a.id},technicianId:fields.technicianId,
        preferredAt:requestFields.preferredAt,serviceId:requestFields.serviceId,quote:{mapValue:{fields:accepted}}}},
        updateTransforms:[{fieldPath:"createdAt",setToServerValue:"REQUEST_TIME"}]},
      {delete:prefix+boardPath+"market"}];
  };
  const attempts=await Promise.all([accept(tech),accept(other)]);
  await commit(b.token,attempts[0],403);
  await commit(a.token,attempts[0].slice(0,2),403);
  await commit(a.token,attempts[0].slice(0,3),403);
  const forged=structuredClone(attempts[0]);
  forged[2].update.fields.quote.mapValue.fields.labour={integerValue:"1"};
  await commit(a.token,forged,403);
  const oldQuote=(await db.doc(offer(other)).get()).data();
  await db.doc(offer(other)).update({expiresAt:new Date(0)});
  await commit(a.token,await accept(other),403);
  await db.doc(offer(other)).set(oldQuote);
  const race=await Promise.all(attempts.map(async writes=>(await fetch(root+":commit",{
    method:"POST",headers:{"Content-Type":"application/json",Authorization:"Bearer "+a.token},
    body:JSON.stringify({writes})})).status));
  assert.equal(race.filter(n=>n===200).length,1,JSON.stringify(race));
  const winner=race[0]===200?tech:other;
  const loser=winner===tech?other:tech;
  await commit(a.token,attempts[0],403);
  await call(root+"/"+bookingPath,winner.token,200);
  await call(root+"/"+bookingPath,loser.token,403);
  await call(root+"/"+pathQ+"/private/address",winner.token,200);
  await call(root+"/"+pathQ+"/private/address",loser.token,403);
  await send(loser,403);
  assert.equal((await db.doc(bookingPath).get()).data().technicianId,winner.id);
  await submit(a,a,"withdraw",200);
  const withdrawn=prefix+offer(tech).replace("/market/","/withdraw/");
  const stamp=[{fieldPath:"updatedAt",setToServerValue:"REQUEST_TIME"}];
  await commit(tech.token,[{update:{name:withdrawn,fields:quote(tech)},updateTransforms:stamp}],200);
  await commit(tech.token,[{update:{name:withdrawn,fields:{status:{stringValue:"withdrawn"}}},
    updateMask:{fieldPaths:["status"]},updateTransforms:stamp}],200);
  await commit(tech.token,[{update:{name:withdrawn,fields:quote(tech)},updateTransforms:stamp}],403);
  console.log("Quote validation, privacy, withdrawal, acceptance race and booking access passed");
  console.log("City/service discovery, expiry and atomic cancellation passed");
  console.log("Schedule, business name and portfolio assertions passed");
  console.log("Directory and bookmark assertions passed");
}
run().catch(error=>{console.error(error);process.exitCode=1;}).finally(()=>db.terminate());
