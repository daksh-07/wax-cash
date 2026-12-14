// Run only on a trusted operator machine. Uses server-side credentials.
import {createClient} from '@supabase/supabase-js';
const [mode,email,name]=process.argv.slice(2);
if(!['owner','rep','manager'].includes(mode)||!email||!name)throw Error('Usage: node --env-file=.env.local scripts/bootstrap.mjs owner|rep|manager email name');
const db=createClient(process.env.NEXT_PUBLIC_SUPABASE_URL,process.env.SUPABASE_SERVICE_ROLE_KEY,{auth:{persistSession:false}});
const {data:orgs,error:orgError}=await db.from('organisations').select('id');if(orgError)throw orgError;
let org=orgs[0]?.id;if(!org){if(mode!=='owner')throw Error('Bootstrap owner first');const {data,error}=await db.from('organisations').insert({name:'WakaWax'}).select().single();if(error)throw error;org=data.id;}
const {data,error}=await db.auth.admin.inviteUserByEmail(email,{redirectTo:process.env.APP_URL+'/auth/callback'});if(error)throw error;
const {error:membershipError}=await db.from('memberships').insert({org_id:org,user_id:data.user.id,name,role:mode,finance:mode==='owner'});if(membershipError)throw membershipError;
if(mode==='owner'){const {data:products}=await db.from('products').select('id').eq('org_id',org).eq('name','Bottle');if(!products.length){const {data:p,error:pe}=await db.from('products').insert({org_id:org,name:'Bottle'}).select().single();if(pe)throw pe;const {error:ve}=await db.from('price_versions').insert({product_id:p.id,effective_at:new Date().toISOString(),price_cents:2500});if(ve)throw ve;}}
console.log('Invitation sent and explicit membership created. Bottle default, if created, is editable through price_versions. No microfibre or pay policy created.');
