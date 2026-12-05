# Technical Architecture — Automation Ops Kit (Activepieces fork)

> Derived from `docs/SPEC.md`. If this conflicts with SPEC, SPEC wins. Upstream internals: upstream docs + pinned code (verify).

## 1. System context
```mermaid
flowchart LR
  OP[Owner laptop - WSL2] -->|ssh + opskit| H1[Dedicated host - client A stack]
  IMG[Official image activepieces/activepieces:tag] --> H1
  H1 -->|alerts, digest, reports - direct| CH[Telegram / Email / Slack]
  H1 -->|backup heartbeats| UK[Uptime Kuma - owner monitoring host]
  UK -->|health checks| H1
  UK -->|down / missed heartbeat| CH
  H1 -->|rclone| BK[(Off-server backups)]
  UR[UptimeRobot] --> UK
```

## 2. Client stack (per client)
Caddy site `https://<domain>` → `app` (:80 inside the container; listens on IPv6 `::`) · `worker` (replicas from config, `AP_FRONTEND_URL=http://app`) · `postgres` (volume `<id>_postgres`) · `redis`. Only Caddy publishes 80/443. Host cron: backup, failed-run detector, host health, heartbeat.

## 3. Repo structure (fork)
```
(upstream, unchanged)   packages/{server,react-ui,shared,pieces/community,...,ee}, docker-compose*.yml, Dockerfile*, tools/, docs/, AGENTS.md, CLAUDE.md, .github/workflows/*
opskit/
  bin/opskit            dispatcher (client, host, render, deploy, backup, restore, upgrade, flows, docs, report, doctor, selftest)
  bin/check             shellcheck + bats (+ --quick)
  lib/*.sh              logging, confirm, validate, render, ssh, docker, alerts
  schema/*.json         client.schema.json, host.schema.json
  templates/            compose.yml.tmpl, env.tmpl, caddy.tmpl, cron.tmpl, client.yaml.tmpl, alerts/, docs/, report/
  agent/                scripts copied to hosts: backup.sh, detect-failed-runs.sh, health.sh, heartbeat.sh
  flows/<template>/     flow.json, README.md, test/, CHECKLIST.md
  hub/                  Uptime Kuma setup notes (+ demo-only ops-hub)
  hosts/                <host>.yaml host registry: IPs, mode, capacity (git-ignored)
  clients/              git-ignored registry
  tests/                bats tests + fixtures
  toolbox/              dev-only Linux toolbox image for Windows without WSL (Dockerfile, run.sh, toolbox.ps1)
packages/pieces/custom/<name>   our pieces
.github/workflows/opskit-ci.yml   (opskit-image.yml is V2)
docs/                   SPEC, ADRs, runbooks/
```
Dependency direction: `bin → lib → templates/schema`; host agent scripts are standalone (no repo needed on hosts).

## 4. Command pattern
parse args → load + validate `client.yaml` → confirm if destructive → act (render/ssh/docker) → verify (health/worker/HTTPS) → record history in `client.yaml` → print summary; non-zero exit on failure; logs in `opskit/clients/<id>/logs/` (git-ignored).

## 5. Key flows
- **Deploy:** render → scp → compose up → wait health → worker check → Caddy reload → HTTPS check → register uptime monitor → heartbeat.
- **Backup:** pg_dump (container) → gzip → age-encrypt `.env` → rclone copy → prune → heartbeat/alert.
- **Restore:** fetch backup → new stack (staging/new host) → load dump → decrypt `.env` → up → smoke tests.
- **Upgrade:** backup → staging restore on new tag → smoke → promote prod → smoke → rollback if needed.
- **Alert:** detector finds failed run → `opskit` alert helper on the host sends it directly to the client's channels (+ owner Telegram) → de-dup window 30 min (state file on host).

## 6. Sizing
Default per client: app 1 GB limit, worker 1 replica 1 GB, postgres 512 MB–1 GB, redis 128 MB; Phase 0 measurements override defaults. Shared hosts (later): warning at 85% memory.

## 7. Cross-cutting
Secrets 600 perms; UTC on hosts; quiet hours per client timezone; all scripts `set -euo pipefail`; shellcheck; idempotency.
