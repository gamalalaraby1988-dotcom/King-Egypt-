begin;
select extensions.plan(22);

insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at)
values ('00000000-0000-4000-8000-000000000711','authenticated','authenticated','vehicle-ownership-test@example.invalid','',pg_catalog.now())
on conflict (id) do nothing;

select extensions.ok(
    not pg_catalog.has_table_privilege('authenticated','private.player_vehicle_ownership','SELECT'),
    'authenticated clients cannot read vehicle ownership'
);
select extensions.ok(
    not pg_catalog.has_table_privilege('anon','private.player_vehicle_ownership','SELECT'),
    'anonymous clients cannot read vehicle ownership'
);
select extensions.ok(
    not pg_catalog.has_table_privilege('authenticated','private.player_vehicle_ownership','INSERT'),
    'authenticated clients cannot grant vehicle ownership'
);
select extensions.ok(
    pg_catalog.has_table_privilege('service_role','private.player_vehicle_ownership','SELECT'),
    'trusted backend can read canonical vehicle ownership'
);
select extensions.ok(
    pg_catalog.has_table_privilege('service_role','private.player_vehicle_ownership','INSERT'),
    'trusted backend can grant verified vehicle ownership'
);
select extensions.ok(
    not pg_catalog.has_table_privilege('service_role','private.player_vehicle_ownership','UPDATE'),
    'ownership records cannot be rewritten through the backend API role'
);
select extensions.ok(
    not pg_catalog.has_table_privilege('service_role','private.player_vehicle_ownership','DELETE'),
    'ownership records cannot be deleted through the backend API role'
);
select extensions.ok(
    not pg_catalog.has_function_privilege('authenticated','public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamp with time zone)','EXECUTE'),
    'authenticated clients cannot call the server ownership lookup'
);
select extensions.ok(
    not pg_catalog.has_function_privilege('anon','public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamp with time zone)','EXECUTE'),
    'anonymous clients cannot call the server ownership lookup'
);
select extensions.ok(
    pg_catalog.has_function_privilege('service_role','public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamp with time zone)','EXECUTE'),
    'trusted backend can call the server ownership lookup'
);
select extensions.ok(
    not (select prosecdef from pg_catalog.pg_proc where oid='public.get_server_player_vehicle_ownership(uuid,text,uuid,timestamp with time zone)'::pg_catalog.regprocedure),
    'ownership lookup runs as SECURITY INVOKER'
);
select extensions.ok(
    not pg_catalog.has_table_privilege('authenticated','private.vehicle_ownership_server_nonces','SELECT'),
    'clients cannot inspect replay-protection nonces'
);
select extensions.is(
    (select count(*)::integer from public.player_profiles where user_id='00000000-0000-4000-8000-000000000711'),
    1,
    'new auth account receives a player profile'
);
select extensions.is(
    (select count(*)::integer from private.player_vehicle_ownership where user_id='00000000-0000-4000-8000-000000000711' and acquisition_source='starter'),
    4,
    'new player automatically receives the four approved starter vehicles'
);

set local role service_role;

insert into private.player_vehicle_ownership(user_id,vehicle_id,acquisition_source,grant_reference)
values ('00000000-0000-4000-8000-000000000711','test_purchase_vehicle','purchase','vehicle_purchase_contract_test');

select extensions.is(
    (select count(*)::integer from private.player_vehicle_ownership where user_id='00000000-0000-4000-8000-000000000711' and vehicle_id='test_purchase_vehicle' and acquisition_source='purchase'),
    1,
    'trusted purchase grant is recorded'
);
select extensions.throws_ok(
    $$insert into private.player_vehicle_ownership(user_id,vehicle_id,acquisition_source,grant_reference)
      values ('00000000-0000-4000-8000-000000000711','another_test_vehicle','purchase','vehicle_purchase_contract_test')$$,
    '23505', null,
    'purchase grant reference cannot be replayed for another vehicle'
);

insert into private.city_session_servers(server_id,region,endpoint,capacity,connected_players,status,lease_expires_at)
values ('vehicle-test-server','test-region','wss://vehicle-test.invalid:2456',8,0,'ready',pg_catalog.now()+interval '2 minutes')
on conflict (server_id) do update
set status='ready', lease_expires_at=excluded.lease_expires_at;

create temporary table ownership_lookup_result on commit drop as
select public.get_server_player_vehicle_ownership(
    '00000000-0000-4000-8000-000000000711',
    'vehicle-test-server',
    '40000000-0000-4000-8000-000000000711',
    pg_catalog.now()
) as result;

select extensions.is(
    (select result->>'authoritative' from ownership_lookup_result),
    'true',
    'registered signed server receives an authoritative ownership response'
);
select extensions.is(
    (select pg_catalog.jsonb_array_length(result->'vehicles') from ownership_lookup_result),
    5,
    'server lookup returns starter and trusted purchase vehicles'
);
select extensions.throws_ok(
    $$select public.get_server_player_vehicle_ownership(
        '00000000-0000-4000-8000-000000000711',
        'vehicle-test-server',
        '40000000-0000-4000-8000-000000000711',
        pg_catalog.now()
    )$$,
    '23505','vehicle_ownership_server_nonce_replayed',
    'replayed server nonce is rejected'
);
select extensions.throws_ok(
    $$select public.get_server_player_vehicle_ownership(
        '00000000-0000-4000-8000-000000000711',
        'unknown-vehicle-server',
        '40000000-0000-4000-8000-000000000712',
        pg_catalog.now()
    )$$,
    '42501','vehicle_ownership_server_not_registered',
    'unregistered game servers cannot query player ownership'
);
select extensions.throws_ok(
    $$select public.get_server_player_vehicle_ownership(
        '00000000-0000-4000-8000-000000000711',
        'vehicle-test-server',
        '40000000-0000-4000-8000-000000000713',
        pg_catalog.now()-interval '2 minutes'
    )$$,
    '22023','vehicle_ownership_timestamp_invalid',
    'stale signed ownership requests are rejected'
);

reset role;
select * from extensions.finish();
rollback;
