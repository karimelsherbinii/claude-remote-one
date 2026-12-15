# Claude Remote One

One manager for all your Claude Code sessions on a Mac. You talk to it by chat or by voice, from a phone app, the Mac app or WhatsApp; it reads every project's sessions, answers from facts (transcripts, git, GitHub), and sends your instructions to the right session or starts a new one.

It was built for one person who runs many projects at once and speaks Egyptian Arabic, so the voice parts (recognition, speech, prompts) default to Egyptian Arabic. Text chat follows whatever language you write in.

> **Important.** The hub drives the Claude Code CLI (`claude -p`, `claude --bg`) on **your own Claude account and subscription**, on your own Mac. It is an independent project: not an Anthropic product, not affiliated with or endorsed by Anthropic. "Claude" is a trademark of Anthropic. You are responsible for using it within [Anthropic's terms](https://www.anthropic.com/legal) and your plan's usage limits. Read [SECURITY.md](SECURITY.md) before exposing it to the internet.

## How it works

```
 phone / Mac app ──HTTPS──► Cloudflare Tunnel + Access ──► hub (127.0.0.1:8787, on your Mac)
 WhatsApp ──► Kapso ◄──polling── hub                           │
 WhatsApp call ──► Kapso webhook ──► hub ◄─ WebRTC audio ─► Meta │
                                                                ▼
                                   manager: one long-lived `claude -p` (stream-json)
                                     ├─ hub MCP tools: list_projects, project_status, session_tail,
                                     │  pr_status, continue_session, start_task, set_my_name
                                     └─ ListAgents / SendMessage to running Claude Code sessions
```

- **hub/** — a small Node/TypeScript server (no framework). It reads Claude Code's session files, runs the **manager**: one long-lived `claude -p` process in stream-json mode whose tools are the hub's MCP server (`src/mcp-tools.ts`) plus `ListAgents`/`SendMessage` to reach running sessions. Stopped sessions are resumed with `claude --bg --resume`; new work starts with `claude --bg` in the project folder; PR state comes from `gh`. The manager says "sent" or "started", never "done", until a transcript shows it.
- **Updates.** When a session finishes or needs you, the manager tells you on its own (in the app, on WhatsApp, optionally as a voice note in a cloned voice).
- **app/** — a Flutter app for iPhone/Android and macOS: chat with streamed replies, a voice call screen (live recognition through the hub, spoken replies), the projects and sessions board, Claude sign-in from the phone.
- **Voice.** Recognition and the backup voice use Azure AI Speech (Egyptian Arabic). Replies can be spoken by ElevenLabs or, on WhatsApp calls, Gemini TTS.
- **WhatsApp** (optional, through [Kapso](https://kapso.ai)): text, voice notes (transcribed), pictures (the manager can open them) and replies to earlier messages. Only the owner's number is answered. **WhatsApp calls** to the hub's number are answered by the manager: WebRTC audio straight between Meta and the Mac (`@roamhq/wrtc`), live recognition, spoken answers, barge-in.
- **infra/** — launchd services for the hub and its Cloudflare Tunnel.

## Requirements

- **macOS** (launchd, `afconvert`, `caffeinate`; the desktop links read the Claude desktop app's files). Tested on Apple silicon only.
- **Claude Code CLI** logged in to your Claude account (`claude auth status`), and the **Claude desktop app** for the "open this session" links.
- **Node.js 22+** (tested on 24), `gh` (logged in) for PR status, `ffmpeg` for voice notes and calls.
- **Flutter 3.x** to build the app.
- For access from outside your Mac: a domain on **Cloudflare** with **Cloudflare Tunnel** (`cloudflared`) and **Cloudflare Access**.
- Optional: an Azure Speech resource, ElevenLabs, a Gemini API key, a Kapso account with a WhatsApp number.

## Setup

```bash
git clone https://github.com/karimelsherbinii/claude-remote-one.git && cd claude-remote-one/hub
cp .env.example .env && chmod 600 .env     # set OWNER_NAME at least
npm ci
env -u ANTHROPIC_API_KEY npm start          # first start writes HUB_TOKEN into .env
```

`ANTHROPIC_API_KEY` must be unset: with it, Claude Code bills the API instead of your subscription. The hub removes it for everything it starts.

**Run it as a service** (starts at login, restarts if it dies, keeps the Mac awake while it runs):

```bash
infra/install-hub-service.sh                # install or reinstall
infra/install-hub-service.sh uninstall
tail -f ~/Library/Logs/command-center-hub.log
launchctl kickstart -k gui/$(id -u)/local.command-center.hub   # restart after a code change
```

**Reach it from your phone** (Cloudflare):

1. `cloudflared tunnel login`, set `HUB_PUBLIC_HOSTNAME` in `hub/.env`, then `infra/install-tunnel-service.sh`.
2. In Cloudflare Zero Trust → Access, add a self-hosted application for that hostname with a **Service Auth** policy and create a **service token** for it. Requests without the token are refused by Cloudflare before they reach your Mac.
3. In the app's connection settings enter the hub address, `HUB_TOKEN`, and the service token's Client ID and Secret.

On the Mac itself the app talks to `http://127.0.0.1:8787` directly.

**The app:**

```bash
cd app
flutter pub get
flutter run -d macos        # or an iPhone / Android device
# development defaults instead of typing them in the app:
#   --dart-define=HUB_ADDRESS=http://127.0.0.1:8787 --dart-define=HUB_TOKEN=...
#   --dart-define=HUB_ACCESS_CLIENT_ID=... --dart-define=HUB_ACCESS_CLIENT_SECRET=...
```

Change the bundle identifiers (`org.icoresoft.commandCenter` in `app/ios`, `app/macos`, `app/android`) to your own before signing and installing.

**WhatsApp:** connect a number in Kapso, install and log in to the `kapso` CLI, set `WHATSAPP_PHONE_NUMBER_ID` and `WHATSAPP_OWNER` (your own number). For calls, also set `KAPSO_API_KEY` and `KAPSO_WEBHOOK_SECRET`, set `HUB_HOOKS_HOSTNAME` and rerun the tunnel installer (that hostname forwards only `/whatsapp/calls`, whose deliveries the hub checks by signature), then register a Kapso "meta" webhook for the number pointing at `https://<hooks hostname>/whatsapp/calls`, and enable calling on the number.

## Settings

All settings live in `hub/.env` ([hub/.env.example](hub/.env.example) lists every one with its default). Variables already set in the environment win.

| Setting | Purpose |
|---|---|
| `OWNER_NAME` | How the manager calls you in its prompts. Default `the owner`. |
| `OWNER_NAME_AR` | Optional: your name in Arabic script. The manager uses exactly this spelling; call greetings address you with it. |
| `HUB_TOKEN` | Bearer token the app sends. Generated on first start. |
| `HUB_HOST`, `HUB_PORT` | Listen address. Default `127.0.0.1:8787`; keep it on localhost. |
| `HUB_CLAUDE_BIN` | The `claude` binary. Default `claude`. |
| `HUB_MANAGER_MODEL` | The manager's model. Default `sonnet`. |
| `HUB_MANAGER_MAX_CONTEXT` | Context tokens after which the manager starts fresh (carrying the last 20 exchanges). Default `60000`. |
| `HUB_DESKTOP_SESSIONS_DIR` | Where the Claude desktop app keeps Code sessions, for "open:" links. |
| `AZURE_SPEECH_KEY`, `AZURE_SPEECH_REGION`, `AZURE_SPEECH_VOICE` | Speech recognition and the backup voice. Voice default `ar-EG-ShakirNeural`. |
| `ELEVENLABS_API_KEY`, `ELEVENLABS_VOICE_ID`, `ELEVENLABS_MODEL` | Optional voice for spoken replies. Model default `eleven_flash_v2_5`. |
| `GEMINI_API_KEY`, `HUB_CALL_VOICE=gemini`, `GEMINI_TTS_VOICE`, `GEMINI_TTS_MODEL`, `GEMINI_TTS_STYLE` | Optional Gemini voice for WhatsApp calls. On the free tier Google may use the text to improve its products. |
| `ICORE_SPEECH_URL`, `ICORE_SPEECH_TOKEN`, `ICORE_SPEECH_VOICE`, `ICORE_SPEECH_TONE`, `ICORE_SPEECH_ADDRESSEE` | Optional voice notes from a local voice-cloning server with this API: `POST /v1/speak`, Bearer token, JSON `{text, language, voice?, tone?, format: "wav", addressee?}` → WAV. |
| `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_OWNER` | The hub's WhatsApp number in Kapso, and the only number it answers (yours). |
| `WHATSAPP_TEMPLATE`, `WHATSAPP_TEMPLATE_LANG`, `WHATSAPP_POLL_MS`, `KAPSO_BIN` | Template for messages after the 24-hour window; polling interval; `kapso` binary. |
| `KAPSO_API_KEY`, `KAPSO_WEBHOOK_SECRET`, `WHATSAPP_CALL_OWNER_USER_ID` | WhatsApp calls. |
| `CALL_ICE_SERVERS`, `CALL_RECORD_DIR`, `HUB_FFMPEG` | Call audio: ICE servers (JSON), debug recordings, `ffmpeg` binary. |
| `HUB_PUBLIC_HOSTNAME`, `HUB_HOOKS_HOSTNAME`, `HUB_TUNNEL_NAME`, `LAUNCHD_LABEL_PREFIX` | Read by the `infra/` install scripts. Label prefix default `local.command-center`. |

The manager's own name («المدير» until you rename it by voice or chat) is kept in `hub/state/assistant.json`.

## Hub API (localhost; everything except health needs the bearer token)

| | |
|---|---|
| `GET /api/health` | no token |
| `GET /api/projects` | projects, sessions, live state |
| `GET /api/sessions/:id/tail?n=8` | a session's last messages |
| `POST /api/chat` `{"text","channel":"chat"\|"voice"}` | ask the manager; Server-Sent Events `delta` / `text` / `tool` / `done` |
| `POST /api/chat/reset` | a new conversation |
| `GET /api/assistant` | the manager's name |
| `GET /api/account`, `POST /api/account/sign-in`, `…/sign-in/code`, `…/sign-in/cancel` | the Claude account; sign in from the phone |
| `GET /api/updates?after=0`, `GET /api/updates/:id/voice-note` | what the manager said on its own |
| `POST /api/speech`, `POST /api/transcribe`, `WS /api/transcribe/stream` | speech for the app's call screen |
| `GET /open/:sessionId` | no token: redirects to the session in the Claude desktop app |
| `POST /whatsapp/calls` | no token, signed by Kapso: WhatsApp call events |

## Development

```bash
cd hub && npx tsc -p . && npm test
cd app && flutter analyze && flutter test
```

`hub/spikes/` holds experiments (a WhatsApp call loopback, voice samples) that are not part of the server.

## Third-party

The hub depends on `@anthropic-ai/claude-agent-sdk` (Anthropic's own license terms, installed from npm, not included here), and on MIT/BSD/Apache-licensed packages (`@modelcontextprotocol/sdk`, `@roamhq/wrtc`, `microsoft-cognitiveservices-speech-sdk`, `ws`, `zod`). The app bundles the Phosphor icon font (MIT, `app/assets/fonts/phosphor/LICENSE`) and loads IBM Plex Sans Arabic through `google_fonts` (SIL OFL). Azure, ElevenLabs, Google, Kapso, Meta and Cloudflare are used under your own accounts and their terms.

## License

[MIT](LICENSE) © 2026 Karim Elsherbiny

---

## بالعربي

**Claude Remote One** مدير واحد لكل sessions بتاعة Claude Code على الماك. بتكلمه شات أو صوت من تطبيق الموبايل أو الماك أو من واتساب؛ بيقرا sessions كل المشاريع، وبيرد من الحقايق (الـ transcripts وgit وGitHub)، وبيبعت أوامرك للـ session الصح أو يبدأ واحدة جديدة. لما session تخلص أو تحتاجك، بيبلّغك لوحده.

- **الـ hub** سيرفر Node/TypeScript صغير على الماك، بيشغّل «المدير»: عملية `claude -p` واحدة شغالة على طول، أدواتها MCP tools من الـ hub، وبتوصل للـ sessions الشغالة بـ `SendMessage`.
- **التطبيق** Flutter للموبايل والماك: شات، مكالمة صوتية، لوحة المشاريع، وتسجيل دخول Claude من الموبايل.
- **واتساب** (اختياري، عن طريق Kapso): رسايل وفويس نوت وصور، ومكالمات صوتية بيرد عليها المدير. بيرد على رقم صاحبه بس.
- الصوت معمول للعامية المصرية (Azure، واختياري ElevenLabs أو Gemini).

**مهم:** الأداة بتشغّل Claude Code على **حسابك واشتراكك أنت** على جهازك. مش منتج من Anthropic، وأنت المسؤول إن استخدامك يبقى في حدود شروط Anthropic وحدود خطتك. اقرا [SECURITY.md](SECURITY.md) قبل ما تفتحها على الإنترنت.

**المتطلبات:** macOS، وClaude Code CLI متسجّل دخول، وتطبيق Claude للماك، وNode 22+، و`gh` و`ffmpeg`، وFlutter للتطبيق، ودومين على Cloudflare (Tunnel + Access) لو هتستخدمه من بره البيت.

**التشغيل باختصار:** انسخ `hub/.env.example` لـ `hub/.env` وحط فيه `OWNER_NAME` (واسمك بالعربي في `OWNER_NAME_AR` لو عايز)، وبعدين `npm ci` و`env -u ANTHROPIC_API_KEY npm start` في `hub/`، أو `infra/install-hub-service.sh` كخدمة دايمة. كل الإعدادات متشرحة في الجدول اللي فوق وفي `hub/.env.example`.

الرخصة MIT.
