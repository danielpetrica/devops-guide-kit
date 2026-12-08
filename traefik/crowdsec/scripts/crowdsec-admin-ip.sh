#!/usr/bin/env bash
#
# CrowdSec dynamic admin-IP helper.
#
# Installed on each production host and invoked over SSH through a forced
# command from the admin workstations:
#
#     ssh <host> get
#     ssh <host> set <ipv4>
#
# It rewrites the BEGIN/END admin-ip block in the whitelist parser and
# hot-reloads CrowdSec. The whitelist is a bind-mounted file of the crowdsec
# container, so rewriting it in place preserves owner and mode.
#
set -euo pipefail

WHITELIST_FILE="${WHITELIST_FILE:-/srv/traefik/crowdsec/parsers/s02-enrich/my-whitelists.yaml}"
CONTAINER="${CONTAINER:-traefik-crowdsec-1}"
DOCKER="${DOCKER:-/usr/bin/docker}"

cmd="${SSH_ORIGINAL_COMMAND:-get}"

current_ip() {
  sed -n '/# BEGIN admin-ip/,/# END admin-ip/p' "$WHITELIST_FILE" \
    | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | head -1 || true
}

require_block() {
  grep -q '# BEGIN admin-ip' "$WHITELIST_FILE" \
    || { echo "admin-ip block missing from ${WHITELIST_FILE}" >&2; exit 3; }
}

case "$cmd" in
  get)
    current_ip
    ;;
  set\ *)
    ip="${cmd#set }"
    printf '%s' "$ip" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$' \
      || { echo "invalid IPv4 address: ${ip}" >&2; exit 2; }
    require_block
    if [ "$(current_ip)" = "$ip" ]; then
      echo "unchanged ${ip}"
      exit 0
    fi
    tmp="$(mktemp)"
    trap 'rm -f "$tmp"' EXIT
    awk -v ip="$ip" '
      /# BEGIN admin-ip/ { print; print "    - \"" ip "\""; skip = 1; next }
      /# END admin-ip/   { skip = 0 }
      !skip              { print }
    ' "$WHITELIST_FILE" > "$tmp"
    cat "$tmp" > "$WHITELIST_FILE"
    "$DOCKER" exec "$CONTAINER" kill -HUP 1 >/dev/null
    echo "updated ${WHITELIST_FILE} -> ${ip}"
    ;;
  *)
    echo "usage: get | set <ipv4>" >&2
    exit 2
    ;;
esac
