create extension if not exists pgcrypto;
create table organisations(id uuid primary key default gen_random_uuid(),name text not null,timezone text not null default 'Australia/Sydney');
create table memberships(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,name text not null,role text not null check(role in ('owner','manager','rep')),finance boolean not null default false,active boolean not null default true,unique(org_id,user_id));
create table invitations(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,email text not null,role text not null check(role in ('owner','manager','rep')),expires_at timestamptz not null,accepted_at timestamptz);
create table sites(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,name text not null,address text not null,latitude double precision,longitude double precision,radius integer not null default 150 check(radius>0),contact text,instructions text,active boolean not null default true);
create table products(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,name text not null,active boolean default true);
create table price_versions(id uuid primary key default gen_random_uuid(),product_id uuid not null references products,effective_at timestamptz not null,price_cents integer not null check(price_cents>=0),unique(product_id,effective_at));
create table site_fees(id uuid primary key default gen_random_uuid(),site_id uuid references sites,effective_at timestamptz not null,cents integer not null check(cents>=0),period text not null);
create table shifts(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,site_id uuid not null references sites,user_id uuid not null references auth.users,starts_at timestamptz not null,ends_at timestamptz not null,published boolean not null default false,lead boolean default false,check(ends_at>starts_at));
create table attendance_events(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,shift_id uuid not null references shifts,kind text not null check(kind in ('in','out')),received_at timestamptz not null default now(),device_at timestamptz not null,offline boolean not null default false,latitude double precision,longitude double precision,accuracy double precision,captured_at timestamptz,distance double precision,verification text not null,reason text,request_key uuid not null unique);
create table active_attendance(user_id uuid primary key references auth.users,shift_id uuid not null references shifts);
create table site_closures(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,site_id uuid not null references sites,user_id uuid not null references auth.users,closed_at timestamptz default now(),active_reps integer not null,reason text);
create table shift_reports(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,shift_id uuid not null unique references shifts,bottles integer not null check(bottles>=0),price_cents integer not null check(price_cents>=0),cash_cents integer not null check(cash_cents>=0),card_cents integer not null check(card_cents>=0),counted_cents integer not null check(counted_cents>=0),opening_stock integer not null,received_stock integer not null,damaged_stock integer not null,closing_stock integer not null,expected_cents integer generated always as(bottles*price_cents) stored,variance_cents integer generated always as(cash_cents+card_cents-bottles*price_cents) stored,status text not null default 'submitted' check(status in ('draft','submitted','under_review','approved','correction_requested','locked')),notes text,updated_at timestamptz default now());
create table report_revisions(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,report_id uuid not null,snapshot jsonb not null,actor uuid not null references auth.users,reason text not null,created_at timestamptz default now());
create table handovers(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,sender uuid not null references auth.users,recipient uuid not null references auth.users,cents integer not null check(cents>0),created_at timestamptz default now(),confirmed_at timestamptz,check(sender<>recipient));
create table announcements(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,title text not null,body text not null,priority text not null default 'normal',expires_at timestamptz,requires_ack boolean default true);
create table acknowledgements(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,announcement_id uuid references announcements,user_id uuid references auth.users,created_at timestamptz default now(),unique(announcement_id,user_id));
create table notifications(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,message text not null,dedupe_key text unique,created_at timestamptz default now());
create table availability(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,day date not null,notes text not null);
create table audit_events(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,actor uuid not null,operation text not null,payload jsonb not null,created_at timestamptz default now());
create table requests(key uuid primary key,user_id uuid not null,result jsonb);
create table square_connections(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,seller_id text not null unique,user_id uuid references auth.users,status text not null default 'disconnected',last_sync_at timestamptz);
create table payments(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,square_id text unique,amount_cents integer not null,status text not null,source text not null check(source in ('manual','square')),paid_at timestamptz not null);
create table files(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,path text not null unique);
create table stock_movements(id uuid primary key default gen_random_uuid(),org_id uuid not null references organisations,user_id uuid not null references auth.users,product_id uuid references products,quantity integer not null,reason text not null,created_at timestamptz default now());
create or replace function member_org() returns uuid language sql stable security definer set search_path=public as $$select org_id from memberships where user_id=auth.uid() and active limit 1$$;
create or replace function is_owner() returns boolean language sql stable security definer set search_path=public as $$select exists(select 1 from memberships where user_id=auth.uid() and active and role='owner')$$;
-- Managers are deliberately denied private financial access until scoped grants are implemented.
do $$declare t text;begin foreach t in array array['organisations','memberships','invitations','sites','products','price_versions','site_fees','shifts','attendance_events','active_attendance','site_closures','shift_reports','report_revisions','handovers','announcements','acknowledgements','notifications','availability','audit_events','requests','square_connections','payments','files','stock_movements'] loop execute format('alter table %I enable row level security',t);end loop;end$$;
create policy org_read on organisations for select using(id=member_org());
create policy member_read on memberships for select using(org_id=member_org() and (user_id=auth.uid() or is_owner()));
do $$declare t text;begin foreach t in array array['sites','products','shifts','site_closures','announcements'] loop execute format('create policy read_org on %I for select using(org_id=member_org())',t);end loop;foreach t in array array['attendance_events','shift_reports','availability','notifications','payments','files','stock_movements','square_connections'] loop execute format('create policy read_private on %I for select using(org_id=member_org() and (user_id=auth.uid() or is_owner()))',t);end loop;end$$;
create policy handover_read on handovers for select using(org_id=member_org() and (sender=auth.uid() or recipient=auth.uid() or is_owner()));
create policy revisions_read on report_revisions for select using(org_id=member_org() and (is_owner() or exists(select 1 from shift_reports r where r.id=report_id and r.user_id=auth.uid())));
create policy prices_read on price_versions for select using(exists(select 1 from products p where p.id=product_id and p.org_id=member_org()));
create policy ack_read on acknowledgements for select using(org_id=member_org() and (user_id=auth.uid() or is_owner()));
create or replace function operate(operation text,payload jsonb,request_key uuid) returns jsonb language plpgsql security definer set search_path=public as $$
declare u uuid:=auth.uid(); o uuid:=member_org(); s shifts; r shift_reports; result jsonb; a boolean; lat double precision; lon double precision; acc double precision; dist double precision; site sites; v text; price integer;
begin
if u is null or o is null then raise exception 'Active membership required';end if;
perform pg_advisory_xact_lock(hashtext(u::text));
select requests.result into result from requests where key=request_key and user_id=u;if found then return result;end if;
if operation in ('site','shift','review','announcement','close') and not is_owner() then raise exception 'Owner permission required';end if;
if operation='site' then insert into sites(org_id,name,address,instructions,contact,latitude,longitude,radius) values(o,payload->>'name',payload->>'address',payload->>'instructions',payload->>'contact',nullif(payload->>'latitude','')::float8,nullif(payload->>'longitude','')::float8,coalesce(nullif(payload->>'radius','')::int,150));
elsif operation='shift' then
if not exists(select 1 from sites where id=(payload->>'site_id')::uuid and org_id=o) or not exists(select 1 from memberships where user_id=(payload->>'user_id')::uuid and org_id=o and active) then raise exception 'Invalid site or staff';end if;
if exists(select 1 from shifts where user_id=(payload->>'user_id')::uuid and tstzrange(starts_at,ends_at) && tstzrange((payload->>'starts_at')::timestamptz,(payload->>'ends_at')::timestamptz)) then raise exception 'Shift overlaps existing assignment';end if;
insert into shifts(org_id,site_id,user_id,starts_at,ends_at,published) values(o,(payload->>'site_id')::uuid,(payload->>'user_id')::uuid,(payload->>'starts_at')::timestamptz,(payload->>'ends_at')::timestamptz,true);
insert into notifications(org_id,user_id,message,dedupe_key) values(o,(payload->>'user_id')::uuid,'New published shift',request_key::text);
elsif operation in ('attendance','report') then
select * into s from shifts where id=(payload->>'shift_id')::uuid and org_id=o and user_id=u and published for update;if not found then raise exception 'Assigned published shift required';end if;
if operation='attendance' then
select exists(select 1 from active_attendance where user_id=u) into a;
if payload->>'kind'='in' then if a then raise exception 'Already clocked in';end if;insert into active_attendance values(u,s.id);
elsif payload->>'kind'='out' then if not exists(select 1 from active_attendance where user_id=u and shift_id=s.id) then raise exception 'Clock in first';end if;delete from active_attendance where user_id=u;
else raise exception 'Invalid attendance action';end if;
select * into site from sites where id=s.site_id;lat:=(payload->>'latitude')::float8;lon:=(payload->>'longitude')::float8;acc:=(payload->>'accuracy')::float8;
if lat is not null and lon is not null and site.latitude is not null then dist:=6371000*acos(least(1,greatest(-1,sin(radians(lat))*sin(radians(site.latitude))+cos(radians(lat))*cos(radians(site.latitude))*cos(radians(lon-site.longitude)))));end if;
v:=case when coalesce((payload->>'offline')::boolean,false) then 'pending_offline' when dist is null then 'unavailable' when acc is null or acc>100 then 'uncertain' when dist+acc<=site.radius then 'within' when dist-acc>site.radius then 'outside' else 'uncertain' end;
insert into attendance_events(org_id,user_id,shift_id,kind,device_at,offline,latitude,longitude,accuracy,captured_at,distance,verification,reason,request_key) values(o,u,s.id,payload->>'kind',(payload->>'device_at')::timestamptz,coalesce((payload->>'offline')::boolean,false),lat,lon,acc,(payload->>'captured_at')::timestamptz,dist,v,payload->>'reason',request_key);
else
select pv.price_cents into price from price_versions pv join products p on p.id=pv.product_id where p.org_id=o and p.name='Bottle' and pv.effective_at<=s.starts_at order by pv.effective_at desc limit 1;if price is null then raise exception 'Configure a Bottle price first';end if;
select * into r from shift_reports where shift_id=s.id;
if found then if r.status not in ('draft','correction_requested') then raise exception 'Report is under review or approved';end if;insert into report_revisions(org_id,report_id,snapshot,actor,reason) values(o,r.id,to_jsonb(r),u,coalesce(payload->>'notes','Rep revision'));delete from shift_reports where id=r.id;end if;
insert into shift_reports(id,org_id,user_id,shift_id,bottles,price_cents,cash_cents,card_cents,counted_cents,opening_stock,received_stock,damaged_stock,closing_stock,notes) values(coalesce(r.id,gen_random_uuid()),o,u,s.id,(payload->>'bottles')::int,price,(payload->>'cash_cents')::int,(payload->>'card_cents')::int,(payload->>'counted_cents')::int,(payload->>'opening_stock')::int,(payload->>'received_stock')::int,(payload->>'damaged_stock')::int,(payload->>'closing_stock')::int,payload->>'notes');end if;
elsif operation='review' then
select * into r from shift_reports where id=(payload->>'id')::uuid and org_id=o for update;if not found then raise exception 'Report unavailable';end if;
if r.status in ('approved','locked') then raise exception 'Approved history is immutable';end if;
if payload->>'status' not in ('under_review','approved','correction_requested','locked') or length(coalesce(payload->>'reason',''))<3 then raise exception 'Status and review reason required';end if;
insert into report_revisions(org_id,report_id,snapshot,actor,reason) values(o,r.id,to_jsonb(r),u,payload->>'reason');update shift_reports set status=payload->>'status',updated_at=now() where id=r.id;
elsif operation='handover' then
if not exists(select 1 from memberships where org_id=o and user_id=(payload->>'recipient')::uuid and active) then raise exception 'Recipient unavailable';end if;
insert into handovers(org_id,sender,recipient,cents) values(o,u,(payload->>'recipient')::uuid,(payload->>'cents')::int);
elsif operation='confirm' then update handovers set confirmed_at=now() where id=(payload->>'id')::uuid and org_id=o and recipient=u and confirmed_at is null;if not found then raise exception 'Pending handover unavailable';end if;
elsif operation='announcement' then insert into announcements(org_id,title,body) values(o,payload->>'title',payload->>'body');
elsif operation='ack' then insert into acknowledgements(org_id,announcement_id,user_id) select o,id,u from announcements where id=(payload->>'id')::uuid and org_id=o on conflict do nothing;
elsif operation='availability' then insert into availability(org_id,user_id,day,notes) values(o,u,(payload->>'day')::date,payload->>'notes');
elsif operation='close' then select * into site from sites where id=(payload->>'site_id')::uuid and org_id=o;if not found then raise exception 'Site unavailable';end if;insert into site_closures(org_id,site_id,user_id,active_reps,reason) values(o,site.id,u,(select count(*) from active_attendance aa join shifts sh on sh.id=aa.shift_id where sh.site_id=site.id),payload->>'reason');
else raise exception 'Unsupported operation';end if;
result:=jsonb_build_object('ok',true);insert into requests values(request_key,u,result);insert into audit_events(org_id,actor,operation,payload) values(o,u,operation,payload);return result;
end$$;
revoke all on function operate(text,jsonb,uuid) from public;grant execute on function operate(text,jsonb,uuid) to authenticated;
-- One organisation per identity in this initial release; avoid ambiguous tenant selection.
create unique index membership_identity on memberships(user_id);
alter table attendance_events add constraint coordinates_valid check ((latitude is null or latitude between -90 and 90) and (longitude is null or longitude between -180 and 180) and (accuracy is null or accuracy>=0));
alter table shift_reports add constraint stock_nonnegative check(opening_stock>=0 and received_stock>=0 and damaged_stock>=0 and closing_stock>=0);
create view cash_balances with(security_invoker=true) as select m.user_id,m.org_id,m.name,
 coalesce((select sum(r.cash_cents) from shift_reports r where r.user_id=m.user_id),0)
 +coalesce((select sum(h.cents) from handovers h where h.recipient=m.user_id and h.confirmed_at is not null),0)
 -coalesce((select sum(h.cents) from handovers h where h.sender=m.user_id and h.confirmed_at is not null),0) as held_cents
 from memberships m where m.active;
-- Receipt storage is private. Object names begin with the authenticated user UUID.
insert into storage.buckets(id,name,public) values('receipts','receipts',false) on conflict do nothing;
create policy receipt_upload on storage.objects for insert to authenticated with check(bucket_id='receipts' and (storage.foldername(name))[1]=auth.uid()::text and member_org() is not null);
create policy receipt_read on storage.objects for select to authenticated using(bucket_id='receipts' and (storage.foldername(name))[1]=auth.uid()::text and member_org() is not null);
