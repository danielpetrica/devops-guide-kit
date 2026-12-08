# Crow CI pipeline kit

Copy `build-push.yml` to `.crow/build-push.yml` in the repo. Every file in
`.crow/` is a workflow; one file per workflow.

## Replace

- `registry.example.net` with your registry host.
- `acme/app` with `<org>/<app>`.
- `agent: default` with a live agent label (for example `agent: build-01`).
- `dc: any` with the agent's datacenter label.
- The test service engine (Postgres 18 here) with your production engine.
- `composer ci:check` with your actual test/lint command.

## Secrets

| Secret | Used by | Notes |
|---|---|---|
| `org_username_docker` | buildx, manifest, deploy | Registry user |
| `org_token_docker` | buildx, manifest, deploy | Registry token, write scope |
| `app_deploy_host` | deploy | `deploy@203.0.113.10` |
| `app_deploy_ssh_key` | deploy | Forced-command restricted key |
| `composer_auth` | composer-vendor | Optional, only for private packages |

## Rules that make this fast and safe

1. Assets and vendor are built once, before any image build.
2. The test gate is a dependency of the image build, not a parallel step.
3. Images are built per role and tagged with the mutable pointer (`web`, `worker`).
4. Immutable tags are derived with manifest mode, which re-tags without a rebuild.
5. Deploy ships `compose.yaml` and `deploy.sh` and runs the health-gated contract.

## Gotchas

- The registry hostname must resolve from inside the build container. If the
  clone step is green but the build cannot push, check container DNS first.
- Ship the compose filename the stack uses. `compose.yml` copied over a stack
  that reads `compose.yaml` is silently ignored by Docker Compose.
- Use `scp -O` with older servers; SFTP-only fallbacks have burned people.
- A manual run has no `CI_COMMIT_TAG`, so immutable-tag and deploy steps are
  guarded by the tag event. Re-run the tag pipeline, do not manually deploy.
