# Claude Remote One hub

The server half of Claude Remote One: a local HTTP API on `127.0.0.1:8787` that runs the manager (a long-lived `claude -p`), its MCP tools, speech, WhatsApp and calls.

Setup, settings and the API are in the [main README](../README.md); every setting is listed in [.env.example](.env.example).

```bash
cp .env.example .env && chmod 600 .env
npm ci
env -u ANTHROPIC_API_KEY npm start
npx tsc -p . && npm test
```

| File | What it does |
|---|---|
| `src/server.ts` | HTTP API, wiring |
| `src/manager.ts` | the manager process (stream-json), its prompts |
| `src/mcp-tools.ts` | the manager's tools (MCP over stdio) |
| `src/sessions.ts`, `src/dispatch.ts` | reading sessions; resuming, starting work, git and `gh` |
| `src/owner.ts` | `OWNER_NAME` / `OWNER_NAME_AR` |
| `src/speech.ts`, `src/elevenlabs.ts`, `src/gemini-tts.ts`, `src/live-transcription.ts` | speech in and out |
| `src/voice-notes.ts`, `src/updates.ts` | what the manager says on its own, and its voice notes |
| `src/whatsapp.ts` | WhatsApp channel through Kapso |
| `src/whatsapp-calls.ts`, `src/call-media.ts`, `src/call-voice.ts` | WhatsApp voice calls |
| `src/desktop-links.ts` | links that open a session in the Claude desktop app |
