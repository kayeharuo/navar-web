const {test}=require('node:test')
const assert=require('node:assert/strict')
const Fastify=require('fastify')
const register=require('../modules/inquiries/routes')
const {definiteFailure,setupPendingReady}=register

test('SMTP ambiguity stays uncertain; only explicit refusal or pre-send failure is retryable',()=>{
 for(const error of [{code:'ETIMEDOUT',command:'DATA'},{code:'ESOCKET'},new Error('Disconnected')]) assert.equal(definiteFailure(error,'smtp'),false)
 for(const error of [{code:'EAUTH'},{code:'EENVELOPE'},{command:'CONN'},{responseCode:451},{responseCode:550}]) assert.equal(definiteFailure(error,'smtp'),true)
 assert.equal(definiteFailure(new Error('Template failed'),'preparation'),true)
})

test('persisted setup pending rows become eligible without in-memory retry records',()=>{
 const now=Date.now()
 const message={i_message_kind:'convert',i_message_sent_at:new Date(now-180000).toISOString()}
 assert.equal(setupPendingReady(message,now),true)
 assert.equal(setupPendingReady({...message,i_message_sent_at:new Date(now).toISOString()},now),false)
 assert.equal(setupPendingReady({...message,i_message_sent_at:new Date(now-4*86400000).toISOString()},now),false)
})

for(const outcome of ['sent','uncertain','refused']) test(`restarted setup queue claims before generating a link: ${outcome}`,async()=>{
 const now=new Date(Date.now()-180000).toISOString()
 const message={i_message_id:1,inquiry_id:1,i_message_admin_id:7,i_message_kind:'convert',i_message_sender_type:'admin',i_message_delivery_status:'pending',i_message_sent_at:now,i_message_request_id:'11111111-1111-4111-8111-111111111111',i_message_message:'Set up your account'}
 const uncertain={...message,i_message_id:2,inquiry_id:2,i_message_delivery_status:'unconfirmed'}
 const row={inquiry_id:1,mall_id:3,inquiry_contact_email:'owner@example.test',inquiry_mall_name:'Example'}
 let links=0,sends=0
 const db={auth:{admin:{generateLink:async()=>{
  assert.equal(message.i_message_delivery_status,'sending','claim must precede link generation')
  links++;return {data:{user:{id:'owner-auth'},properties:{action_link:'https://example.test/setup'}}}
 }}},from(table){
  let update,filters=[],offset=0,end=Infinity
  const q={select(){return q},order(){return q},limit(n){end=n-1;return q},range(a,b){offset=a;end=b;return q},update(value){update=value;return q},
   eq(k,v){filters.push(r=>r[k]===v);return q},in(k,v){filters.push(r=>v.includes(r[k]));return q},gte(k,v){filters.push(r=>r[k]>=v);return q},lt(k,v){filters.push(r=>r[k]<v);return q},
   async maybeSingle(){return {data:read()[0]||null}},async single(){return {data:read()[0]}},then(resolve,reject){return Promise.resolve().then(()=>({data:read()})).then(resolve,reject)}}
  function read(){
   let rows=table==='inquiry_message'?[message,uncertain]:table==='inquiry'?[row]:table==='admin'?[{admin_id:7,mall_id:3,admin_email:'owner@example.test',admin_is_primary:true,admin_auth_user_id:'owner-auth',admin_account_status:'partial',admin_full_name:'Reviewer'}]:table==='mall_admin_account'?[{admin_id:7,setup_completed_at:null}]:[]
   rows=rows.filter(r=>filters.every(f=>f(r))).slice(offset,end+1)
   if(update) rows.forEach(r=>Object.assign(r,update))
   return rows
  }
  return q
 }}
 const app=Fastify();app.decorate('supabase',db)
 register(app,{env:{SUPABASE_URL:'https://example.test',SMTP_USER:'navar@gmail.com',MALL_ADMIN_ORIGIN:'http://localhost:5174'},transportFactory:()=>({close(){},async sendMail(){
  sends++
  if(outcome==='uncertain')throw Object.assign(new Error('timeout after DATA'),{code:'ETIMEDOUT',command:'DATA'})
  if(outcome==='refused')throw Object.assign(new Error('recipient refused'),{code:'EENVELOPE',responseCode:550})
  return {accepted:['owner@example.test']}
 }})})
 try{
  await app.ready()
  for(let i=0;i<300 && ['pending','sending'].includes(message.i_message_delivery_status);i++)await new Promise(r=>setImmediate(r))
  assert.equal(links,1);assert.equal(sends,1)
  assert.equal(message.i_message_delivery_status,{sent:'sent',uncertain:'unconfirmed',refused:'failed'}[outcome])
  assert.equal(uncertain.i_message_delivery_status,'unconfirmed')
 }finally{await app.close()}
})
