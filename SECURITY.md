# Security

Claude Remote One runs Claude Code **with tools on your Mac, on your Claude account**. Anyone who can talk to the hub can make Claude read your projects, send instructions to your sessions and start new work in your folders. Treat access to the hub like access to your shell.

- **Keep the hub on localhost.** It listens on `127.0.0.1` by default. Do not bind it to `0.0.0.0` or open its port on your router.
- **Reach it from outside only through Cloudflare Tunnel with Cloudflare Access** in front (a service token the app sends), plus the hub's own bearer token (`HUB_TOKEN`). Without both, do not expose it.
- **Secrets stay in `hub/.env`** (`chmod 600`, ignored by git), with the app's copies in the device's secure storage. Never commit `.env`, `hub/state/`, `hub/manager-home/` or voice samples.
- **Unauthenticated routes** are limited to `/api/health`, `/open/:sessionId` (a redirect to a `claude://` link) and `/whatsapp/calls`, which accepts only deliveries carrying a valid HMAC signature from your Kapso webhook secret. The optional hooks hostname forwards only that path.
- **WhatsApp answers only the owner's number** (`WHATSAPP_OWNER`); messages and calls from any other number are ignored or rejected.
- **Messages to running sessions cannot approve permissions**: a session that needs a permission still asks you in Claude Code itself.
- Third-party services you enable (Azure, ElevenLabs, Google Gemini, Kapso/Meta, Cloudflare) receive the text or audio they process, under your accounts and their terms. Gemini's free tier may use the text to improve Google's products.

## Reporting a problem

Please report security issues privately through GitHub's "Report a vulnerability" (Security tab of this repository) rather than in a public issue.
