import { assertEquals } from "jsr:@std/assert@1";
import { createVehicleOwnershipHandler, type VehicleOwnershipRuntime } from "../functions/vehicle-ownership/index.ts";

const SERVER_ID = "city-test-01";
const USER_ID = "10000000-0000-4000-8000-000000000001";
const NONCE = "40000000-0000-4000-8000-000000000001";
const NOW = 1_800_000_000;
const SECRET = new Uint8Array(32).fill(9);
const SECRET_B64 = btoa(String.fromCharCode(...SECRET));
const PUBLISHABLE = "sb_publishable_test";
const SERVICE = "sb_secret_test";
const VALUES: Record<string, string | undefined> = {
  SUPABASE_URL: "https://project.invalid",
  SUPABASE_PUBLISHABLE_KEYS: JSON.stringify({ default: PUBLISHABLE }),
  SUPABASE_SECRET_KEYS: JSON.stringify({ default: SERVICE }),
  KING_CITY_VEHICLE_SERVER_KEYS_JSON: JSON.stringify({ [SERVER_ID]: SECRET_B64 }),
};

function runtime(fetcher: typeof fetch, overrides: Record<string, string | undefined> = {}): VehicleOwnershipRuntime {
  const values = { ...VALUES, ...overrides };
  return { env: (name) => values[name], fetcher, nowSeconds: () => NOW };
}

async function signed(body: Record<string, unknown>, nonce = NONCE, timestamp = NOW) {
  const raw = JSON.stringify(body);
  const key = await crypto.subtle.importKey("raw", SECRET, { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const signature = new Uint8Array(await crypto.subtle.sign(
    "HMAC", key, new TextEncoder().encode(`${timestamp}\n${nonce}\n${raw}`),
  ));
  const hex = Array.from(signature, (byte) => byte.toString(16).padStart(2, "0")).join("");
  return new Request("https://edge.invalid/vehicle-ownership", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: PUBLISHABLE,
      "x-king-city-timestamp": String(timestamp),
      "x-king-city-nonce": nonce,
      "x-king-city-signature": hex,
    },
    body: raw,
  });
}

function requestBody(overrides: Record<string, unknown> = {}) {
  return { server_id: SERVER_ID, user_id: USER_ID, ...overrides };
}

Deno.test("method, configuration, and API-key guards fail closed", async () => {
  let calls = 0;
  const handler = createVehicleOwnershipHandler(runtime(async () => { calls++; return Response.json({}); }));
  assertEquals((await handler(new Request("https://edge.invalid", { method: "GET" }))).status, 405);
  const missingKeys = createVehicleOwnershipHandler(runtime(fetch, { KING_CITY_VEHICLE_SERVER_KEYS_JSON: undefined }));
  assertEquals((await missingKeys(await signed(requestBody()))).status, 401);
  const noConfig = createVehicleOwnershipHandler(runtime(fetch, { SUPABASE_SECRET_KEYS: undefined }));
  assertEquals((await noConfig(await signed(requestBody()))).status, 503);
  const bad = await signed(requestBody());
  const headers = new Headers(bad.headers);
  headers.set("apikey", "wrong");
  assertEquals((await handler(new Request(bad.url, { method: "POST", headers, body: await bad.text() }))).status, 401);
  assertEquals(calls, 0);
});

Deno.test("valid signed request forwards only verified identity and replay proof", async () => {
  let url = "";
  let payload: Record<string, unknown> = {};
  let headers = new Headers();
  const handler = createVehicleOwnershipHandler(runtime(async (input, init) => {
    url = String(input);
    payload = JSON.parse(String(init?.body));
    headers = new Headers(init?.headers);
    return Response.json({ authoritative: true, user_id: USER_ID, server_id: SERVER_ID, vehicles: ["pharaonic_scooter", "toyota_corolla"] });
  }));
  const request = await signed(requestBody());
  const nonce = request.headers.get("x-king-city-nonce");
  const response = await handler(request);
  const data = await response.json();
  assertEquals(response.status, 200);
  assertEquals(url.endsWith("/rpc/get_server_player_vehicle_ownership"), true);
  assertEquals(headers.get("apikey"), SERVICE);
  assertEquals(payload.p_user_id, USER_ID);
  assertEquals(payload.p_server_id, SERVER_ID);
  assertEquals(payload.p_nonce, nonce);
  assertEquals(payload.p_issued_at, new Date(NOW * 1000).toISOString());
  assertEquals(data.authoritative, true);
  assertEquals(data.vehicles.length, 2);
});

Deno.test("invalid HMAC and stale timestamp never contact the database", async () => {
  let calls = 0;
  const handler = createVehicleOwnershipHandler(runtime(async () => { calls++; return Response.json({}); }));
  const request = await signed(requestBody());
  const headers = new Headers(request.headers);
  headers.set("x-king-city-signature", "0".repeat(64));
  assertEquals((await handler(new Request(request.url, { method: "POST", headers, body: await request.text() }))).status, 401);
  assertEquals((await handler(await signed(requestBody(), "40000000-0000-4000-8000-000000000002", NOW - 61))).status, 401);
  assertEquals(calls, 0);
});

Deno.test("malformed identity and unexpected client fields are rejected", async () => {
  let calls = 0;
  const handler = createVehicleOwnershipHandler(runtime(async () => { calls++; return Response.json({}); }));
  assertEquals((await handler(await signed(requestBody({ user_id: "not-a-uuid" })))).status, 400);
  assertEquals((await handler(await signed(requestBody({ vehicles: ["fake_car"] }), "40000000-0000-4000-8000-000000000003"))).status, 400);
  assertEquals(calls, 0);
});

Deno.test("unregistered server and replay conflicts are not exposed as ownership", async () => {
  const unregistered = createVehicleOwnershipHandler(runtime(async () => new Response("vehicle_ownership_server_not_registered", { status: 403 })));
  assertEquals((await unregistered(await signed(requestBody(), "40000000-0000-4000-8000-000000000004"))).status, 403);
  const replay = createVehicleOwnershipHandler(runtime(async () => new Response("vehicle_ownership_server_nonce_replayed", { status: 409 })));
  assertEquals((await replay(await signed(requestBody(), "40000000-0000-4000-8000-000000000005"))).status, 409);
});

Deno.test("malformed database responses fail closed", async () => {
  const malformed = createVehicleOwnershipHandler(runtime(async () =>
    Response.json({ authoritative: true, user_id: USER_ID, server_id: SERVER_ID, vehicles: ["../forged"] })));
  assertEquals((await malformed(await signed(requestBody(), "40000000-0000-4000-8000-000000000006"))).status, 502);
  const wrongUser = createVehicleOwnershipHandler(runtime(async () =>
    Response.json({ authoritative: true, user_id: "20000000-0000-4000-8000-000000000001", server_id: SERVER_ID, vehicles: [] })));
  assertEquals((await wrongUser(await signed(requestBody(), "40000000-0000-4000-8000-000000000007"))).status, 502);
});

Deno.test("database outage is not acknowledged as ownership", async () => {
  const handler = createVehicleOwnershipHandler(runtime(async () => { throw new Error("offline"); }));
  assertEquals((await handler(await signed(requestBody(), "40000000-0000-4000-8000-000000000008"))).status, 503);
});

Deno.test("oversized body is rejected", async () => {
  const handler = createVehicleOwnershipHandler(runtime(fetch));
  const body = "x".repeat(2000);
  const response = await handler(new Request("https://edge.invalid", {
    method: "POST",
    headers: { "Content-Type": "application/json", apikey: PUBLISHABLE, "Content-Length": String(body.length) },
    body,
  }));
  assertEquals(response.status, 413);
});
