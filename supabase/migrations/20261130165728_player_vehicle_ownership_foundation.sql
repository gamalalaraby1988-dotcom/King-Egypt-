-- Server-authoritative player vehicle ownership foundation (TEST project first).
-- Starter inventory mirrors scripts/vehicle_store_manager.gd DEFAULT_OWNED.

create schema if not exists private;

create table if not exists private.player_vehicle_ownership (
    user_id uuid not null references auth.users(id) on delete cascade,
    vehicle_id text not null
        check (vehicle_id ~ '^[a-z0-9][a-z0-9_]{0,63}$'),
    acquisition_source text not null
        check (acquisition_source in ('starter', 'purchase', 'admin_grant', 'migration_import')),
    grant_reference text,
    granted_at timestamptz not null default pg_catalog.now(),
    primary key (user_id, vehicle_id),
    constraint player_vehicle_purchase_reference_required
        check (acquisition_source <> 'purchase' or grant_reference is not null),
    constraint player_vehicle_grant_reference_valid
        check (grant_reference is null or grant_reference ~ '^[a-zA-Z0-9][a-zA-Z0-9_.:-]{0,127}$')
);

create unique index if not exists player_vehicle_ownership_grant_reference_uidx
    on private.player_vehicle_ownership(user_id, grant_reference)
    where grant_reference is not null;

alter table private.player_vehicle_ownership enable row level security;
alter table private.player_vehicle_ownership force row level security;

revoke all on table private.player_vehicle_ownership from public, anon, authenticated;
grant select, insert on table private.player_vehicle_ownership to service_role;
grant usage on schema private to service_role;

drop policy if exists player_vehicle_ownership_service_all on private.player_vehicle_ownership;
create policy player_vehicle_ownership_service_all
    on private.player_vehicle_ownership
    for all to service_role
    using (true) with check (true);

create or replace function private.grant_starter_vehicle_ownership()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
    insert into private.player_vehicle_ownership(user_id, vehicle_id, acquisition_source)
    values
        (new.user_id, 'pharaonic_scooter', 'starter'),
        (new.user_id, 'toyota_corolla', 'starter'),
        (new.user_id, 'hyundai_elantra', 'starter'),
        (new.user_id, 'byd_qin_plus', 'starter')
    on conflict (user_id, vehicle_id) do nothing;
    return new;
end;
$function$;

revoke all on function private.grant_starter_vehicle_ownership() from public, anon, authenticated, service_role;

drop trigger if exists grant_starter_vehicle_ownership_after_profile_insert on public.player_profiles;
create trigger grant_starter_vehicle_ownership_after_profile_insert
after insert on public.player_profiles
for each row execute function private.grant_starter_vehicle_ownership();

insert into private.player_vehicle_ownership(user_id, vehicle_id, acquisition_source)
select p.user_id, v.vehicle_id, 'starter'
from public.player_profiles p
cross join (values
    ('pharaonic_scooter'),
    ('toyota_corolla'),
    ('hyundai_elantra'),
    ('byd_qin_plus')
) as v(vehicle_id)
on conflict (user_id, vehicle_id) do nothing;

comment on table private.player_vehicle_ownership is
'Server-only canonical player vehicle ownership. Clients cannot read or mutate this table; purchase grants must be written by trusted backend code after authoritative wallet settlement.';
comment on function private.grant_starter_vehicle_ownership() is
'Creates the four approved starter vehicle ownership records whenever a player profile is provisioned.';
