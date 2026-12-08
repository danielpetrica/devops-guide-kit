#!/usr/bin/env bash
#
# Keep the admin-ip entry in every production host's CrowdSec whitelist in
# sync with this network's current public IPv4 address.
#
# Run from a workstation on a timer. Reads the current value from each host
# first and only pushes when it differs, so steady state is a no-op.
#
set -euo pipefail

KEY="${CROWDSEC_SYNC_KEY:-$HOME/.ssh/crowdsec_sync}"
# Space-separated user@host list. The SSH key must be forced-command restricted
# to crowdsec-admin-ip.sh on each target.
TARGETS=(${CROWDSEC_SYNC_TARGETS:-"deploy@203.0.113.10 root@203.0.113.11"})
SSH_OPTS=(-i "$KEY" -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new)

ip=""
for url in https://api.ipify.org https://ipv4.icanhazip.com https://ifconfig.me/ip; do
  candidate="$(curl -fsS --max-time 8 "$url" 2>/dev/null | tr -d '[:space:]')" || candidate=""
  if printf '%s' "$candidate" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; then
    ip="$candidate"
    break
  fi
done

if [ -z "$ip" ]; then
  echo "crowdsec-sync: could not determine public IPv4 from any resolver" >&2
  exit 1
fi

rc=0
for target in "${TARGETS[@]}"; do
  saved="$(ssh "${SSH_OPTS[@]}" "$target" get 2>/dev/null || true)"
  if [ "$saved" = "$ip" ]; then
    echo "crowdsec-sync: ${target} already set to ${ip}"
    continue
  fi
  if out="$(ssh "${SSH_OPTS[@]}" "$target" set "$ip" 2>&1)"; then
    echo "crowdsec-sync: ${target} ${out}"
  else
    echo "crowdsec-sync: ${target} FAILED: ${out}" >&2
    rc=1
  fi
done
exit "$rc"
