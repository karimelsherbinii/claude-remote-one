// WhatsApp voice calls to the hub's number, answered by the manager.
//
// Kapso forwards Meta's `calls` webhook events to POST /whatsapp/calls (a
// "meta" kind webhook on the number), signed with X-Webhook-Signature: the hex
// HMAC-SHA256 of the raw body under the webhook's secret. A call arrives as a
// `connect` event carrying Meta's SDP offer. The hub answers it through Kapso's
// Meta proxy (pre_accept, then accept, with the same SDP answer); the audio
// itself is WebRTC straight between Meta and this Mac (call-media.ts), and the
// conversation runs in call-voice.ts.
//
// A call the hub cannot take (not the owner, speech not set up, the manager
// out of usage, another call live) is rejected at once: Meta can turn calling
// off for a number whose calls ring unanswered.
//
//   KAPSO_API_KEY=...            (Kapso → Integrations → API keys)
//   KAPSO_WEBHOOK_SECRET=...     (the secret_key the webhook was registered with)
//   WHATSAPP_CALL_OWNER_USER_ID= (optional: the owner's business-scoped user id, when
//                                 a call carries only from_user_id and no number)
// plus WHATSAPP_PHONE_NUMBER_ID and WHATSAPP_OWNER (whatsapp.ts).
import { createHmac, timingSafeEqual } from "node:crypto";
import type { IncomingMessage, ServerResponse } from "node:http";

export const CALLS_WEBHOOK_PATH = "/whatsapp/calls";
const KAPSO_META_API = "https://api.kapso.ai/meta/whatsapp/v24.0";
/** Kapso's webhook body limit in its own example. */
const MAX_WEBHOOK_BYTES = 1024 * 1024;
/** Meta needs an answer within seconds or the call rings out. */
const ANSWER_TIMEOUT_MS = 8_000;
/** After pre_accept, how long audio gets to connect before the call is accepted anyway. */
const CONNECT_BEFORE_ACCEPT_MS = 4_000;
/** After accept, how long audio still gets before the hub hangs up (Kapso's starter waits 30 s). */
const CONNECT_AFTER_ACCEPT_MS = 15_000;
/** A call ends by itself after this long, so a forgotten call cannot run up the line. */
const MAX_CALL_MS = 30 * 60_000;
/** Ended call ids remembered, so a late or repeated connect cannot restart one. */
const REMEMBERED_CALLS = 200;
const REMEMBERED_DELIVERIES = 1000;

export interface CallsConfig {
  phoneNumberId: string;
  /** Owner's number, digits only. */
  owner: string;
  ownerUserId: string | null;
  apiKey: string;
  webhookSecret: string;
}

/** On only when everything the calls need is in .env. */
export function callsConfig(env: NodeJS.ProcessEnv = process.env): CallsConfig | null {
  const phoneNumberId = env.WHATSAPP_PHONE_NUMBER_ID?.trim();
  const owner = env.WHATSAPP_OWNER?.trim().replace(/\D/g, "");
  const apiKey = env.KAPSO_API_KEY?.trim();
  const webhookSecret = env.KAPSO_WEBHOOK_SECRET?.trim();
  if (!phoneNumberId || !owner || !apiKey || !webhookSecret) return null;
  return { phoneNumberId, owner, ownerUserId: env.WHATSAPP_CALL_OWNER_USER_ID?.trim() || null, apiKey, webhookSecret };
}

/** True when `signature` is the hex HMAC-SHA256 of `raw` under `secret`. */
export function verifyKapsoSignature(raw: Buffer, signature: string | undefined, secret: string): boolean {
  if (!secret || !signature || !/^[a-f0-9]{64}$/i.test(signature)) return false;
  const want = createHmac("sha256", secret).update(raw).digest();
  return timingSafeEqual(want, Buffer.from(signature, "hex"));
}

export interface CallEvent {
  kind: "call";
  /** Dedupe key: the delivery key plus the event's position, or null without a delivery key. */
  key: string | null;
  phoneNumberId: string;
  id: string;
  event: string;
  direction: string | null;
  /** The caller's number when Meta sends it (digits only). */
  from: string | null;
  fromUserId: string | null;
  sdpType: string | null;
  sdp: string | null;
}

export interface CallStatusEvent {
  kind: "status";
  key: string | null;
  phoneNumberId: string;
  id: string;
  status: string;
}

/** The call events and call statuses in one Kapso delivery (other fields, like messages, are skipped). */
export function parseCallEvents(body: any, deliveryKey: string | null = null): (CallEvent | CallStatusEvent)[] {
  const out: (CallEvent | CallStatusEvent)[] = [];
  const entries = Array.isArray(body?.entry) ? body.entry : [];
  entries.forEach((entry: any, e: number) => {
    const changes = Array.isArray(entry?.changes) ? entry.changes : [];
    changes.forEach((change: any, c: number) => {
      if (change?.field !== "calls") return;
      const value = change.value ?? {};
      const phoneNumberId = String(value.metadata?.phone_number_id ?? "");
      const key = (kind: string, i: number) => (deliveryKey ? `${deliveryKey}:${e}:${c}:${kind}:${i}` : null);
      (Array.isArray(value.calls) ? value.calls : []).forEach((call: any, i: number) => {
        if (typeof call?.id !== "string" || typeof call?.event !== "string") return;
        out.push({
          kind: "call",
          key: key("calls", i),
          phoneNumberId,
          id: call.id,
          event: call.event,
          direction: typeof call.direction === "string" ? call.direction : null,
          from: typeof call.from === "string" ? call.from.replace(/\D/g, "") || null : null,
          fromUserId: typeof call.from_user_id === "string" ? call.from_user_id : null,
          sdpType: typeof call.session?.sdp_type === "string" ? call.session.sdp_type : null,
          sdp: typeof call.session?.sdp === "string" ? call.session.sdp : null,
        });
      });
      (Array.isArray(value.statuses) ? value.statuses : []).forEach((s: any, i: number) => {
        if (typeof s?.id !== "string") return;
        out.push({ kind: "status", key: key("statuses", i), phoneNumberId, id: s.id, status: String(s.status ?? "") });
      });
    });
  });
  return out;
}

export type CallAction = "pre_accept" | "accept" | "reject" | "terminate";

export type CallActionResult = { ok: true } | { ok: false; status: number; code: string | null; message: string };

/** Answers and ends calls (Kapso's Meta proxy; tests pass a fake). */
export interface CallActions {
  act(callId: string, action: CallAction, sdpAnswer?: string): Promise<CallActionResult>;
}

/** POST {phone_number_id}/calls through Kapso. Never throws: a failure comes back as a result. */
export class KapsoCallActions implements CallActions {
  constructor(
    private readonly phoneNumberId: string,
    private readonly apiKey: string,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async act(callId: string, action: CallAction, sdpAnswer?: string): Promise<CallActionResult> {
    const body: Record<string, unknown> = { messaging_product: "whatsapp", call_id: callId, action };
    if (sdpAnswer) body.session = { sdp_type: "answer", sdp: sdpAnswer };
    try {
      const res = await this.fetchImpl(`${KAPSO_META_API}/${this.phoneNumberId}/calls`, {
        method: "POST",
        headers: { "X-API-Key": this.apiKey, "Content-Type": "application/json" },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(ANSWER_TIMEOUT_MS),
      });
      const text = await res.text();
      let data: any = {};
      try {
        data = JSON.parse(text);
      } catch {
        /* not JSON */
      }
      if (res.ok && data?.success === true) return { ok: true };
      // 409s are {"error": "...", "code": "answered_elsewhere"}; 400/401 are Meta-style {"error": {"message", "code"}}.
      const code = typeof data?.code === "string" ? data.code : data?.error?.code != null ? String(data.error.code) : null;
      const message = typeof data?.error === "string" ? data.error : data?.error?.message ?? text.slice(0, 200);
      return { ok: false, status: res.status, code, message: String(message) };
    } catch (e) {
      return { ok: false, status: 0, code: null, message: String((e as Error)?.message ?? e) };
    }
  }
}

/** The audio side of one call (call-media.ts; tests pass a fake). */
export interface CallMedia {
  /** Applies Meta's offer and returns the SDP answer, ICE candidates included. */
  answer(offerSdp: string): Promise<string>;
  /** Resolves once audio can flow; false when it did not within `timeoutMs`. */
  waitConnected(timeoutMs: number): Promise<boolean>;
  /** Called when the connection drops for good. */
  onFailed(listener: () => void): void;
  close(): void;
}

/** The spoken conversation on a connected call (call-voice.ts; tests pass a fake). */
export interface CallConversation {
  /** Greets the owner and starts listening (made before the call is accepted, started once audio flows). */
  start(): void;
  stop(): void;
}

export interface CallsDeps {
  createMedia(): CallMedia;
  createConversation(media: CallMedia, callId: string): CallConversation;
  /** Why the hub cannot take a call right now, or null when it can. */
  unavailable(): string | null;
  log?: (line: string) => void;
}

type CallState = "answering" | "accepted" | "live" | "ended";

interface ActiveCall {
  id: string;
  state: CallState;
  media: CallMedia | null;
  conversation: CallConversation | null;
  timer: NodeJS.Timeout | null;
}

export class WhatsAppCalls {
  private readonly calls = new Map<string, ActiveCall>();
  private readonly ended: string[] = [];
  private readonly deliveries = new Set<string>();
  private readonly log: (line: string) => void;

  constructor(
    private readonly config: CallsConfig,
    private readonly actions: CallActions,
    private readonly deps: CallsDeps,
  ) {
    this.log = deps.log ?? ((line) => console.log(`${new Date().toISOString()} whatsapp call ${line}`));
  }

  /** The state of a call, for tests and logs. */
  stateOf(callId: string): CallState | null {
    return this.calls.get(callId)?.state ?? (this.ended.includes(callId) ? "ended" : null);
  }

  /** The webhook route: verify, answer 200 at once, then handle the events. */
  async handleHttp(req: IncomingMessage, res: ServerResponse): Promise<void> {
    if (req.method !== "POST") return reply(res, 405, { error: "method not allowed" });
    let raw: Buffer;
    try {
      raw = await readRaw(req, MAX_WEBHOOK_BYTES);
    } catch {
      return reply(res, 413, { error: "body too large" });
    }
    const signature = header(req, "x-webhook-signature");
    if (!verifyKapsoSignature(raw, signature, this.config.webhookSecret)) {
      this.log(`webhook refused: bad signature`);
      return reply(res, 401, { error: "invalid signature" });
    }
    let body: unknown;
    try {
      body = JSON.parse(raw.toString("utf8"));
    } catch {
      return reply(res, 400, { error: "invalid JSON" });
    }
    reply(res, 200, { ok: true });
    this.receive(body, header(req, "x-idempotency-key") ?? null);
  }

  /** Handles one verified delivery (already acknowledged). */
  receive(body: unknown, deliveryKey: string | null): void {
    for (const event of parseCallEvents(body, deliveryKey)) {
      if (event.key) {
        if (this.deliveries.has(event.key)) continue;
        remember(this.deliveries, event.key, REMEMBERED_DELIVERIES);
      }
      if (event.phoneNumberId && event.phoneNumberId !== this.config.phoneNumberId) continue;
      if (event.kind === "status") {
        this.log(`${event.id} status ${event.status}`);
        continue;
      }
      if (event.event === "connect") void this.onConnect(event);
      else if (event.event === "terminate") this.end(event.id, "caller hung up");
      else this.log(`${event.id} event ${event.event}`);
    }
  }

  private isOwner(call: CallEvent): boolean {
    if (call.from) return call.from === this.config.owner;
    return Boolean(this.config.ownerUserId && call.fromUserId === this.config.ownerUserId);
  }

  private async onConnect(event: CallEvent): Promise<void> {
    if (this.calls.has(event.id) || this.ended.includes(event.id)) return; // repeated or late
    if (event.direction && event.direction !== "USER_INITIATED") return; // the hub never dials out
    const call: ActiveCall = { id: event.id, state: "answering", media: null, conversation: null, timer: null };
    this.calls.set(event.id, call);

    const refuse = async (reason: string) => {
      this.log(`${event.id} rejected: ${reason}`);
      const result = await this.actions.act(event.id, "reject");
      if (!result.ok) this.log(`${event.id} reject failed: ${describe(result)}`);
      this.finish(call);
    };
    if (!this.isOwner(event)) {
      // Not secret, and needed once to fill WHATSAPP_CALL_OWNER_USER_ID if Meta sends no number.
      return refuse(`not the owner (from ${event.from ?? "-"}, user id ${event.fromUserId ?? "-"})`);
    }
    if (!event.sdp || event.sdpType !== "offer") return refuse("no SDP offer");
    const live = [...this.calls.values()].some((c) => c !== call && c.state !== "ended");
    if (live) return refuse("another call is live");
    const reason = this.deps.unavailable();
    if (reason) return refuse(reason);

    this.log(`${event.id} answering`);
    try {
      call.media = this.deps.createMedia();
      call.media.onFailed(() => this.hangUp(call, "audio connection lost"));
      const sdp = await withTimeout(call.media.answer(event.sdp), ANSWER_TIMEOUT_MS, "SDP answer took too long");
      if (isEnded(call)) return;
      // Made now, so its greeting is synthesized while the call is being answered.
      call.conversation = this.deps.createConversation(call.media, event.id);

      const pre = await this.actions.act(event.id, "pre_accept", sdp);
      if (!pre.ok) return this.failed(call, "pre_accept", pre);
      const early = await call.media.waitConnected(CONNECT_BEFORE_ACCEPT_MS);
      if (isEnded(call)) return;

      const accepted = await this.actions.act(event.id, "accept", sdp);
      if (!accepted.ok) return this.failed(call, "accept", accepted);
      call.state = "accepted";
      if (!early && !(await call.media.waitConnected(CONNECT_AFTER_ACCEPT_MS))) {
        return this.hangUp(call, "audio never connected");
      }
      if (isEnded(call)) return; // hung up meanwhile

      call.state = "live";
      call.timer = setTimeout(() => this.hangUp(call, "call too long"), MAX_CALL_MS);
      call.timer.unref?.();
      call.conversation.start();
      this.log(`${event.id} live`);
    } catch (e) {
      const message = String((e as Error)?.message ?? e);
      if (call.state === "answering") return refuse(message);
      return this.hangUp(call, message);
    }
  }

  /** An action Kapso refused: a 409 means the call is gone or someone else took it. */
  private async failed(call: ActiveCall, action: CallAction, result: CallActionResult): Promise<void> {
    if (call.state === "ended") return;
    this.log(`${call.id} ${action} failed: ${describe(result)}`);
    const gone = !result.ok && (result.code === "answered_elsewhere" || result.code === "call_ended");
    if (gone) return this.finish(call);
    if (call.state === "answering") {
      await this.actions.act(call.id, "reject");
      return this.finish(call);
    }
    return this.hangUp(call, `${action} failed`);
  }

  /** The hub ends the call. */
  async hangUp(call: ActiveCall, reason: string): Promise<void> {
    if (call.state === "ended") return;
    this.log(`${call.id} hanging up: ${reason}`);
    this.finish(call);
    const result = await this.actions.act(call.id, "terminate");
    if (!result.ok && result.code !== "call_ended") this.log(`${call.id} terminate failed: ${describe(result)}`);
  }

  /** The caller (or Meta) ended the call. */
  private end(callId: string, reason: string): void {
    const call = this.calls.get(callId);
    if (!call) return;
    this.log(`${callId} ended: ${reason}`);
    this.finish(call);
  }

  private finish(call: ActiveCall): void {
    if (call.state === "ended") return;
    call.state = "ended";
    if (call.timer) clearTimeout(call.timer);
    call.conversation?.stop();
    call.media?.close();
    this.calls.delete(call.id);
    this.ended.push(call.id);
    if (this.ended.length > REMEMBERED_CALLS) this.ended.shift();
  }
}

/** Read through a call so TypeScript does not narrow the state across awaits (it changes meanwhile). */
function isEnded(call: ActiveCall): boolean {
  return call.state === "ended";
}

function describe(result: CallActionResult): string {
  return result.ok ? "ok" : `${result.status} ${result.code ?? ""} ${result.message}`.replace(/\s+/g, " ").trim();
}

function remember(set: Set<string>, key: string, max: number): void {
  set.add(key);
  if (set.size > max) set.delete(set.values().next().value!);
}

function withTimeout<T>(promise: Promise<T>, ms: number, message: string): Promise<T> {
  let timer: NodeJS.Timeout;
  return Promise.race([
    promise.finally(() => clearTimeout(timer)),
    new Promise<T>((_, reject) => (timer = setTimeout(() => reject(new Error(message)), ms))),
  ]);
}

function header(req: IncomingMessage, name: string): string | undefined {
  const value = req.headers[name];
  return Array.isArray(value) ? value[0] : value;
}

function reply(res: ServerResponse, status: number, body: unknown): void {
  res.writeHead(status, { "content-type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(body));
}

async function readRaw(req: IncomingMessage, limit: number): Promise<Buffer> {
  let size = 0;
  const chunks: Buffer[] = [];
  for await (const c of req) {
    size += c.length;
    if (size > limit) throw new Error("body too large");
    chunks.push(c as Buffer);
  }
  return Buffer.concat(chunks);
}
