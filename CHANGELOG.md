# Changelog

All notable changes to the kit. Tags are `kit-vMAJOR.MINOR.PATCH`; the guide
pages record the kit version they were verified against.

## Unreleased

Status: P0 fixes implemented in the workspace; clean-box verification still pending.

### Fixed
- Postgres 18 volume path, mount modes and storage layout.
- `deploy.sh` env loading order, 2xx-only health gate, rollback tag persistence.
- CrowdSec AppSec config installation and healthcheck.
- Backup sidecar image, database type, retention and staleness check.
- Worker image includes `pdo_pgsql`.
- Smoke test 2xx logic and origin-blocked capture.
- Traefik: captcha template shipped, dead plugin removed, `moduleName` casing.

### Added
- `STATUS.yml`, `VERSION`, `GUIDE.md` and the verify scripts.
- `.dockerignore` and runtime `APP_KEY` injection.

## kit-v1.0.0 (planned)

First verified release: fresh `docker compose up`, `deploy.sh --check`, a deploy,
a rollback, a backup and a restore drill all pass on a clean 4 GB box.
