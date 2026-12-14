#!/bin/zsh
# Publishes the hub at https://$HUB_PUBLIC_HOSTNAME through its own Cloudflare
# Tunnel and runs cloudflared under launchd. Put that hostname behind
# Cloudflare Access (a service token the app sends); see the README.
# Webhooks from services that cannot pass Access (Kapso's WhatsApp call events)
# come in on an optional second hostname, $HUB_HOOKS_HOSTNAME, which has no
# Access application and forwards only the webhook paths listed below: anything
# else there gets cloudflared's 404 and never reaches the hub. The hub checks
# each webhook's own signature (hub/src/whatsapp-calls.ts).
#   infra/install-tunnel-service.sh            create or reinstall
#   infra/install-tunnel-service.sh uninstall  stop and remove the agent
# Settings (environment or hub/.env): HUB_PUBLIC_HOSTNAME (required),
# HUB_HOOKS_HOSTNAME (optional), HUB_TUNNEL_NAME (default command-center),
# LAUNCHD_LABEL_PREFIX (default local.command-center).
# Needs `cloudflared tunnel login` done once (~/.cloudflared/cert.pem).
set -eu
source "${0:A:h}/settings.sh"

TUNNEL="$(setting HUB_TUNNEL_NAME command-center)"
HOSTNAME="$(setting HUB_PUBLIC_HOSTNAME)"
HOOKS_HOSTNAME="$(setting HUB_HOOKS_HOSTNAME)"
# Regex of the paths the hooks hostname forwards (anchored).
HOOKS_PATHS='^/whatsapp/calls$'
LABEL="$LABEL_PREFIX.tunnel"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
CONFIG="$HOME/.cloudflared/$TUNNEL.yml"
LOG="$HOME/Library/Logs/command-center-tunnel.log"
CLOUDFLARED="$(command -v cloudflared)"
DOMAIN="gui/$(id -u)"

launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
if [[ "${1:-}" == "uninstall" ]]; then
  rm -f "$PLIST"
  echo "Removed $LABEL (tunnel and DNS record kept)"
  exit 0
fi
if [[ -z "$HOSTNAME" ]]; then
  echo "Set HUB_PUBLIC_HOSTNAME (e.g. agent.example.com) in hub/.env or the environment." >&2
  exit 1
fi

tunnel_id() {
  "$CLOUDFLARED" tunnel list --name "$TUNNEL" --output json 2>/dev/null |
    /usr/bin/python3 -I -c 'import json,sys; t=json.load(sys.stdin) or []; print(t[0]["id"] if t else "")'
}
# `tunnel info` exits 0 even for a missing tunnel, so look it up by name.
TUNNEL_ID="$(tunnel_id)"
if [[ -z "$TUNNEL_ID" ]]; then
  "$CLOUDFLARED" tunnel create "$TUNNEL"
  TUNNEL_ID="$(tunnel_id)"
fi

cat > "$CONFIG" <<YAML
# Command Center hub on $HOSTNAME (installed by infra/install-tunnel-service.sh).
tunnel: $TUNNEL_ID
credentials-file: $HOME/.cloudflared/$TUNNEL_ID.json
# QUIC (UDP 7844) is blocked or flaky on some networks; HTTP/2 over 443 stays up.
protocol: http2

ingress:
  - hostname: $HOSTNAME
    service: http://127.0.0.1:8787
$( [[ -n "$HOOKS_HOSTNAME" ]] && printf '  - hostname: %s\n    path: %s\n    service: http://127.0.0.1:8787\n' "$HOOKS_HOSTNAME" "$HOOKS_PATHS" )
  - service: http_status:404
YAML

# Pass this tunnel's config: without it cloudflared reads ~/.cloudflared/config.yml
# and may point the record at another tunnel of yours instead.
"$CLOUDFLARED" tunnel --config "$CONFIG" route dns --overwrite-dns "$TUNNEL_ID" "$HOSTNAME"
if [[ -n "$HOOKS_HOSTNAME" ]]; then
  "$CLOUDFLARED" tunnel --config "$CONFIG" route dns --overwrite-dns "$TUNNEL_ID" "$HOOKS_HOSTNAME"
fi

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array>
    <string>$CLOUDFLARED</string><string>tunnel</string><string>--no-autoupdate</string>
    <string>--config</string><string>$CONFIG</string><string>run</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>10</integer>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PLIST

plutil -lint "$PLIST" >/dev/null
launchctl bootstrap "$DOMAIN" "$PLIST"
echo "Installed $LABEL: https://$HOSTNAME${HOOKS_HOSTNAME:+ and https://$HOOKS_HOSTNAME ($HOOKS_PATHS)} -> 127.0.0.1:8787 (log: $LOG)"
