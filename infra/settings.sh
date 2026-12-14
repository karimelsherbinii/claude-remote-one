# Sourced by the install scripts. A setting comes from the environment first,
# then from hub/.env (KEY=value lines), then from the default given.
#   setting HUB_PUBLIC_HOSTNAME            → value, or "" when unset
#   setting LAUNCHD_LABEL_PREFIX local.x   → value, or local.x
HUB_ENV_FILE="${0:A:h}/../hub/.env"

setting() {
  local value="${(P)1:-}"
  if [[ -z "$value" && -f "$HUB_ENV_FILE" ]]; then
    value="$(sed -n "s/^$1=//p" "$HUB_ENV_FILE" | tail -1)"
    value="${value%\"}"; value="${value#\"}"; value="${value%\'}"; value="${value#\'}"
  fi
  print -r -- "${value:-${2:-}}"
}

# launchd labels of the hub and the tunnel: <prefix>.hub and <prefix>.tunnel.
LABEL_PREFIX="$(setting LAUNCHD_LABEL_PREFIX local.command-center)"
