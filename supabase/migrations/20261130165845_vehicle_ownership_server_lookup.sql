-- Backend-only vehicle ownership lookup for registered dedicated city servers.
create table if not exists private.vehicle_ownership_server_nonces (
    server_id text not null
        check (server_id ~ '^[a-zA-Z0-9][a-zA-Z0-9_-]{2,63}$'),
    nonce uuid not null,
    expires_at timestamptz not null,
    created_at timestamptz not null default pg_catalog.now(),
    primary key (server_id, nonce)
);

create index if not exists vehicle_ownership_server_nonces_expiry_idx
    on private.vehicle_ownership_server_nonces(expires_at);

alter table private.vehicle_ownership_server_nonces enable row level security;
alter table private.vehicle_ownership_server_nonces force row level security;
revoke all on table private.vehicle_ownership_server_nonces from public, anon, authenticated;
grant select, insert, delete on table private.vehicle_ownership_server_nonces to service_role;

drop policy if exists vehicle_ownership_server_nonces_service_all on private.vehicle_ownership_server_nonces;
create policy vehicle_ownership_server_nonces_service_all
    on private.vehicle_ownership_server_nonces
    for all to service_role
    using (true) with check (true);

create or replace function public.get_server_player_vehicle_ownership(
    p_user_id uuid,
    p_server_id text,
    p_nonce uuid,
    p_issued_at timestamptz
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $function$
declare
    v_vehicles jsonb;
begin
    if p_user_id is null or p_nonce is null
       or p_server_id is null
       or p_server_id !~ '^[a-zA-Z0-9][a-zA-Z0-9_-]{2,63}$'
       or p_issued_at is null then
        raise exception 'vehicle_ownership_request_invalid' using errcode = '22023';
    end if;

    if p_issued_at > pg_catalog.now() + interval '30 seconds'
       or p_issued_at < pg_catalog.now() - interval '60 seconds' then
        raise exception 'vehicle_ownership_timestamp_invalid' using errcode = '22023';
    end if;

    if not exists (
        select 1
        from private.city_session_servers s
        where s.server_id = p_server_id
          and s.status in ('ready', 'draining')
          and s.lease_expires_at > pg_catalog.now()
    ) then
        raise exception 'vehicle_ownership_server_not_registered' using errcode = '42501';
    end if;

    delete from private.vehicle_ownership_server_nonces
    where expires_at <= pg_catalog.now();

    insert into private.vehicle_ownership_server_nonces(server_id, nonce, expires_at)
    values (p_server_id, p_nonce, pg_catalog.now() + interval '10 minutes')
    on conflict (server_id, nonce) do nothing;

    if not found then
        raise exception 'vehicle_ownership_server_nonce_replayed' using errcode = '23505';
    end if;

    select coalesce(
        pg_catalog.jsonb_agg(o.vehicle_id order by o.vehicle_id),
        '[]'::jsonb
    )
    into v_vehicles
    from private.player_vehicle_ownership o
    where o.user_id = p_user_id;

    return pg_catalog.jsonb_build_object(
        'authoritative', true,
        'user_id', p_user_id,
        'server_id', p_server_id,
        'vehicles', v_vehicles
    );
end;
$function$;

revoke all on function public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamptz)
    from public, anon, authenticated;
grant execute on function public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamptz)
    to service_role;

comment on function public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamptz) is
'Returns canonical vehicle ownership only to the trusted backend after the caller has verified a registered city server HMAC. Nonces are one-use and timestamps are bounded.';
