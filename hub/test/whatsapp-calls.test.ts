import assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import { createServer } from "node:http";
import type { AddressInfo } from "node:net";
import { test } from "node:test";
import {
  CALLS_WEBHOOK_PATH,
  callsConfig,
  KapsoCallActions,
  parseCallEvents,
  verifyKapsoSignature,
  WhatsAppCalls,
  type CallAction,
  type CallActionResult,
  type CallConversation,
  type CallMedia,
  type CallsConfig,
} from "../src/whatsapp-calls.js";

const OWNER = "201000000000";
const PHONE = "100000000000001"; // a made-up phone_number_id
const SECRET = "test-secret";
const config: CallsConfig = { phoneNumberId: PHONE, owner: OWNER, ownerUserId: null, apiKey: "k", webhookSecret: SECRET };
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
const sign = (raw: string, secret = SECRET) => createHmac("sha256", secret).update(raw).digest("hex");

function delivery(calls: object[] = [], statuses: object[] = [], phone = PHONE) {
  return {
    object: "whatsapp_business_account",
    entry: [{ changes: [{ field: "calls", value: { metadata: { phone_number_id: phone }, calls, ...(statuses.length ? { statuses } : {}) } }] }],
  };
}
const connect = (id = "wacid.1", from: string | null = OWNER, extra: object = {}) => ({
  id,
  event: "connect",
  direction: "USER_INITIATED",
  ...(from ? { from } : {}),
  session: { sdp_type: "offer", sdp: "v=0 OFFER" },
  ...extra,
});

function fakeActions(answers: Partial<Record<CallAction, CallActionResult>> = {}) {
  const log: string[] = [];
  const sdps: string[] = [];
  return {
    log,
    sdps,
    act: async (callId: string, action: CallAction, sdp?: string) => {
      log.push(`${action}:${callId}`);
      if (sdp) sdps.push(sdp);
      return answers[action] ?? ({ ok: true } as CallActionResult);
    },
  };
}

function fakeMedia(connects = true) {
  const media = {
    closed: false,
    failed: [] as (() => void)[],
    answer: async (offer: string) => `ANSWER for ${offer}`,
    waitConnected: async () => connects,
    onFailed: (l: () => void) => void media.failed.push(l),
    close: () => void (media.closed = true),
  };
  return media;
}

function setup(opts: { unavailable?: string | null; connects?: boolean; answers?: Partial<Record<CallAction, CallActionResult>> } = {}) {
  const actions = fakeActions(opts.answers);
  const medias: ReturnType<typeof fakeMedia>[] = [];
  const conversations: { started: boolean; stopped: boolean }[] = [];
  const logs: string[] = [];
  const calls = new WhatsAppCalls(config, actions, {
    createMedia: () => {
      const m = fakeMedia(opts.connects ?? true);
      medias.push(m);
      return m as CallMedia;
    },
    createConversation: () => {
      const c = { started: false, stopped: false };
      conversations.push(c);
      return { start: () => void (c.started = true), stop: () => void (c.stopped = true) } as CallConversation;
    },
    unavailable: () => opts.unavailable ?? null,
    log: (l) => logs.push(l),
  });
  return { calls, actions, medias, conversations, logs };
}

test("config is off until the Kapso key and the webhook secret are set", () => {
  const base = { WHATSAPP_PHONE_NUMBER_ID: PHONE, WHATSAPP_OWNER: "+20 100 000 0000" };
  assert.equal(callsConfig(base), null);
  assert.equal(callsConfig({ ...base, KAPSO_API_KEY: "k" }), null);
  const c = callsConfig({ ...base, KAPSO_API_KEY: "k", KAPSO_WEBHOOK_SECRET: "s" });
  assert.equal(c?.owner, OWNER);
  assert.equal(c?.ownerUserId, null);
});

test("signature: the hex HMAC-SHA256 of the raw body, nothing else", () => {
  const raw = Buffer.from('{"a":1}');
  assert.equal(verifyKapsoSignature(raw, sign('{"a":1}'), SECRET), true);
  assert.equal(verifyKapsoSignature(raw, sign('{"a":1}').toUpperCase(), SECRET), true);
  assert.equal(verifyKapsoSignature(raw, sign('{"a":1}', "other"), SECRET), false);
  assert.equal(verifyKapsoSignature(Buffer.from('{"a": 1}'), sign('{"a":1}'), SECRET), false);
  assert.equal(verifyKapsoSignature(raw, undefined, SECRET), false);
  assert.equal(verifyKapsoSignature(raw, "abc", SECRET), false);
  assert.equal(verifyKapsoSignature(raw, `sha256=${sign('{"a":1}')}`, SECRET), false);
  assert.equal(verifyKapsoSignature(raw, sign('{"a":1}', ""), ""), false);
});

test("parse: calls and statuses with positional dedupe keys; other fields skipped", () => {
  const body = delivery([connect("wacid.A"), { id: "wacid.A", event: "terminate" }], [{ id: "wacid.A", status: "COMPLETED" }]);
  body.entry[0].changes.push({ field: "messages", value: { metadata: { phone_number_id: PHONE }, calls: [connect("wacid.X")] } as any });
  const events = parseCallEvents(body, "d1");
  assert.deepEqual(
    events.map((e) => [e.kind, e.id, e.key, e.kind === "call" ? e.event : e.status]),
    [
      ["call", "wacid.A", "d1:0:0:calls:0", "connect"],
      ["call", "wacid.A", "d1:0:0:calls:1", "terminate"],
      ["status", "wacid.A", "d1:0:0:statuses:0", "COMPLETED"],
    ],
  );
  const first = events[0];
  assert.equal(first.kind === "call" && first.sdp, "v=0 OFFER");
  assert.equal(first.kind === "call" && first.from, OWNER);
  assert.equal(parseCallEvents(body)[0].key, null);
  assert.deepEqual(parseCallEvents({}), []);
  assert.deepEqual(parseCallEvents({ entry: [{ changes: [{ field: "calls", value: { calls: [{ event: "connect" }] } }] }] }), []);
});

test("owner's call: answer, pre_accept, accept with the same SDP, then the conversation starts", async () => {
  const { calls, actions, conversations } = setup();
  calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  assert.deepEqual(actions.log, ["pre_accept:wacid.1", "accept:wacid.1"]);
  assert.deepEqual(actions.sdps, ["ANSWER for v=0 OFFER", "ANSWER for v=0 OFFER"]);
  assert.equal(calls.stateOf("wacid.1"), "live");
  assert.equal(conversations[0].started, true);
});

test("terminate from the caller stops the conversation and closes the audio", async () => {
  const { calls, medias, conversations, actions } = setup();
  calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  calls.receive(delivery([{ id: "wacid.1", event: "terminate" }]), "d2");
  assert.equal(calls.stateOf("wacid.1"), "ended");
  assert.equal(conversations[0].stopped, true);
  assert.equal(medias[0].closed, true);
  assert.ok(!actions.log.includes("terminate:wacid.1"), "the caller already ended it");
});

test("a repeated or late connect never restarts a call", async () => {
  const { calls, actions } = setup();
  calls.receive(delivery([connect()]), "d1");
  calls.receive(delivery([connect()]), "d1"); // same delivery again
  calls.receive(delivery([connect()]), "d2"); // same call, new delivery
  await sleep(10);
  calls.receive(delivery([{ id: "wacid.1", event: "terminate" }]), "d3");
  calls.receive(delivery([connect()]), "d4"); // after it ended
  await sleep(10);
  assert.deepEqual(actions.log, ["pre_accept:wacid.1", "accept:wacid.1"]);
});

test("reject: someone else's call, at once, with no audio set up", async () => {
  const { calls, actions, medias, logs } = setup();
  calls.receive(delivery([connect("wacid.2", "201999999999")]), "d1");
  await sleep(10);
  assert.deepEqual(actions.log, ["reject:wacid.2"]);
  assert.equal(medias.length, 0);
  assert.equal(calls.stateOf("wacid.2"), "ended");
  assert.match(logs.join("\n"), /not the owner/);
});

test("a call with only a business-scoped user id is the owner's only when it matches the configured one", async () => {
  const known = new WhatsAppCalls({ ...config, ownerUserId: "EG.123" }, fakeActions(), {
    createMedia: () => fakeMedia() as CallMedia,
    createConversation: () => ({ start() {}, stop() {} }),
    unavailable: () => null,
    log: () => {},
  });
  known.receive(delivery([connect("wacid.3", null, { from_user_id: "EG.123" })]), null);
  await sleep(10);
  assert.equal(known.stateOf("wacid.3"), "live");

  const { calls, actions } = setup();
  calls.receive(delivery([connect("wacid.4", null, { from_user_id: "EG.123" })]), null);
  await sleep(10);
  assert.deepEqual(actions.log, ["reject:wacid.4"]);
});

test("reject when the hub cannot answer (speech missing, manager out of usage)", async () => {
  const { calls, actions, medias, logs } = setup({ unavailable: "speech recognition (Azure) is not set up" });
  calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  assert.deepEqual(actions.log, ["reject:wacid.1"]);
  assert.equal(medias.length, 0);
  assert.match(logs.join("\n"), /Azure/);
});

test("reject a second call while one is live", async () => {
  const { calls, actions } = setup();
  calls.receive(delivery([connect("wacid.1")]), "d1");
  await sleep(10);
  calls.receive(delivery([connect("wacid.2")]), "d2");
  await sleep(10);
  assert.deepEqual(actions.log, ["pre_accept:wacid.1", "accept:wacid.1", "reject:wacid.2"]);
  assert.equal(calls.stateOf("wacid.1"), "live");
});

test("audio that never connects: accepted, then the hub hangs up", async () => {
  const { calls, actions, medias, conversations } = setup({ connects: false });
  calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  assert.deepEqual(actions.log, ["pre_accept:wacid.1", "accept:wacid.1", "terminate:wacid.1"]);
  assert.equal(conversations[0].started, false, "never greets a call with no audio");
  assert.equal(conversations[0].stopped, true);
  assert.equal(medias[0].closed, true);
});

test("pre_accept refused: reject; answered elsewhere: just let go", async () => {
  const refused = setup({ answers: { pre_accept: { ok: false, status: 400, code: "100", message: "bad sdp" } } });
  refused.calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  assert.deepEqual(refused.actions.log, ["pre_accept:wacid.1", "reject:wacid.1"]);
  assert.equal(refused.medias[0].closed, true);

  const elsewhere = setup({ answers: { accept: { ok: false, status: 409, code: "answered_elsewhere", message: "Answered elsewhere" } } });
  elsewhere.calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  assert.deepEqual(elsewhere.actions.log, ["pre_accept:wacid.1", "accept:wacid.1"]);
  assert.equal(elsewhere.calls.stateOf("wacid.1"), "ended");
});

test("audio lost on a live call: the hub hangs up", async () => {
  const { calls, actions, medias, conversations } = setup();
  calls.receive(delivery([connect()]), "d1");
  await sleep(10);
  medias[0].failed.forEach((l) => l());
  await sleep(10);
  assert.ok(actions.log.includes("terminate:wacid.1"));
  assert.equal(conversations[0].stopped, true);
});

test("events for another number are ignored", async () => {
  const { calls, actions } = setup();
  calls.receive(delivery([connect()], [], "999"), "d1");
  await sleep(10);
  assert.deepEqual(actions.log, []);
});

test("webhook route: 401 on a bad signature, 200 and handled on a good one", async () => {
  const { calls, actions } = setup();
  const server = createServer((req, res) => void calls.handleHttp(req, res));
  await new Promise<void>((r) => server.listen(0, "127.0.0.1", r));
  const url = `http://127.0.0.1:${(server.address() as AddressInfo).port}${CALLS_WEBHOOK_PATH}`;
  try {
    const raw = JSON.stringify(delivery([connect()]));
    const bad = await fetch(url, { method: "POST", body: raw, headers: { "x-webhook-signature": sign(raw, "wrong") } });
    assert.equal(bad.status, 401);
    const none = await fetch(url, { method: "POST", body: raw });
    assert.equal(none.status, 401);
    assert.equal((await fetch(url)).status, 405);
    await sleep(10);
    assert.deepEqual(actions.log, []);

    const good = await fetch(url, { method: "POST", body: raw, headers: { "x-webhook-signature": sign(raw), "x-idempotency-key": "k1" } });
    assert.equal(good.status, 200);
    await sleep(20);
    assert.deepEqual(actions.log, ["pre_accept:wacid.1", "accept:wacid.1"]);
  } finally {
    server.close();
  }
});

test("Kapso actions: the request Kapso documents, and its two error shapes", async () => {
  const requests: { url: string; init: RequestInit }[] = [];
  let next: Response = new Response(JSON.stringify({ messaging_product: "whatsapp", success: true }));
  const fetchImpl = (async (url: string, init: RequestInit) => (requests.push({ url, init }), next)) as unknown as typeof fetch;
  const api = new KapsoCallActions(PHONE, "key-1", fetchImpl);

  assert.deepEqual(await api.act("wacid.1", "pre_accept", "SDP"), { ok: true });
  assert.equal(requests[0].url, `https://api.kapso.ai/meta/whatsapp/v24.0/${PHONE}/calls`);
  assert.equal((requests[0].init.headers as Record<string, string>)["X-API-Key"], "key-1");
  assert.deepEqual(JSON.parse(String(requests[0].init.body)), {
    messaging_product: "whatsapp",
    call_id: "wacid.1",
    action: "pre_accept",
    session: { sdp_type: "answer", sdp: "SDP" },
  });
  await api.act("wacid.1", "reject");
  assert.equal(JSON.parse(String(requests[1].init.body)).session, undefined);

  next = new Response(JSON.stringify({ error: "Answered elsewhere", code: "answered_elsewhere" }), { status: 409 });
  assert.deepEqual(await api.act("wacid.1", "accept", "SDP"), { ok: false, status: 409, code: "answered_elsewhere", message: "Answered elsewhere" });
  next = new Response(JSON.stringify({ error: { message: "Invalid SDP", type: "OAuthException", code: 400 } }), { status: 400 });
  assert.deepEqual(await api.act("wacid.1", "accept", "SDP"), { ok: false, status: 400, code: "400", message: "Invalid SDP" });
});
