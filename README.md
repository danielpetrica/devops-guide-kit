# DevOps guide kit

Runnable configuration for deploying a web app on a single VPS: Cloudflare-only
origin, Traefik, CrowdSec with AppSec, a pull-only deploy contract, backups and
an agent workflow. Companion to the guide at https://danielpetrica.com/devops-guide.

Status: **pre-release, not verified yet**. The kit is being tested on a clean
box before the first `kit-v1.0.0` tag. Do not deploy it to anything you care
about until that tag exists.

## Layout

| Path | What it does |
|---|---|
| `traefik/` | Traefik static config, compose file, file provider, CrowdSec, dashboard, captcha template |
| `firewall/` | DOCKER-USER chain allowing only Cloudflare and the tailnet |
| `ci/build-push.yml` | Crow CI pipeline: build once, test gate, immutable tags, deploy |
| `deploy/compose.yml` | app stack: web, worker, scheduler, Postgres, Redis, backup sidecar |
| `deploy/deploy.sh` | pull-only deploy contract with maintenance mode, health gate and rollback |
| `deploy/Dockerfile` | one Dockerfile, one image per role |
| `scripts/smoke-test.sh` | external proof: public 2xx, 2xx health, blocked origin, no /metrics |

## Order of operations

1. Read the guide's `deployment-contract` page and fill the fact sheet.
2. Harden the box (`vps-hardening`), then close the origin (`cloudflare-origin-lockdown`).
3. Bring up `traefik/`, then an app with `deploy/`.
4. Run `scripts/smoke-test.sh` and the restore drill before calling it done.

## House rules

- Every file is a template: placeholders are `example.com`, `203.0.113.x`,
  `100.64.0.x`. Replace them before use.
- Never commit `.env`, `.storage/`, `.postgres-db/`, `backups/` or the
  registry credentials file.
- Pin images by digest for production once the version is verified.

## License

MIT. See LICENSE.
