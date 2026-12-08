# CrowdSec kit

These files are bind-mounted into the CrowdSec container by the edge
`compose.yml`. The container initializes its config volume on first start;
mounting individual files over the defaults is what makes upgrades simple.

## What goes where

| Kit path | Container path | Notes |
|---|---|---|
| `acquis.d/traefik.yaml` | `/etc/crowdsec/acquis.d/traefik.yaml` | Reads Traefik JSON logs through the docker socket |
| `acquis.d/appsec.yaml` | `/etc/crowdsec/acquis.d/appsec.yaml` | In-band AppSec listener on 7422 |
| `profiles.yaml` | `/etc/crowdsec/profiles.yaml` | Captcha first, ban later |
| `config.yaml.local` | `/etc/crowdsec/config.yaml.local` | LAPI trusted IPs, Prometheus |
| `parsers/s02-enrich/my-whitelists.yaml` | same path | Own infrastructure whitelist |
| `scripts/crowdsec-admin-ip.sh` | host path, root, 755 | Forced-command helper |
| `scripts/crowdsec-sync-home-ip.sh` | workstation, 755 | Timer-driven IP sync |

## Install order

```bash
# 1. Start the stack once so the volumes initialize
cd /srv/traefik
docker compose up -d crowdsec
docker compose exec crowdsec cscli collections install crowdsecurity/appsec-virtual-patching
docker compose exec crowdsec cscli collections install crowdsecurity/appsec-generic-rules

# 2. Create the bouncer key the Traefik plugin reads
docker compose exec crowdsec cscli bouncers add traefik --output raw \
  > secrets/crowdsec-lapi-key
chmod 600 secrets/crowdsec-lapi-key

# 3. Restart Traefik so the plugin loads the key
docker compose up -d traefik
```

## Admin IP sync

The sync script runs on the admin workstation, not the servers. Install the
helper on each server and lock the sync key to it:

```bash
# on the server
install -m 755 crowdsec-admin-ip.sh /usr/local/sbin/crowdsec-admin-ip
# /home/deploy/.ssh/authorized_keys
command="/usr/local/sbin/crowdsec-admin-ip",no-agent-forwarding,no-port-forwarding,no-pty ssh-ed25519 AAAA... crowdsec-sync
```

Then run `crowdsec-sync-home-ip.sh` from a systemd timer on the workstation.
Steady state is a no-op; it only rewrites when your public IP changes.

## Canary

Prove the whitelist still discriminates, not just that it exists:

```bash
# own IP is whitelisted
curl -sI https://app.example.com/ | head -1
docker compose exec crowdsec cscli explain --log "$(tail -n 1 < access log line)" --type traefik

# a non-whitelisted IP still gets decisions
docker compose exec crowdsec cscli decisions list --origin crowdsec
```

If you widen the whitelist during an incident, narrow it before closing the
incident. The canary is the check that catches the leftover hole.
