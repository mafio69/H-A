# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Docker Compose stack for a self-hosted home automation setup (Home Assistant + Zigbee2MQTT +
voice assistant pipeline), running on a single host at `/home/mariusz/app/home-assistant-docker-compose/`.
There is no application source code to build/lint/test — changes here are almost entirely YAML
(compose, HA config, Z2M config) and container lifecycle operations. Treat this as infrastructure
config, not a software project with a build pipeline.

## Common commands

```bash
docker-compose up -d              # start/apply the whole stack
docker-compose up -d <service>    # (re)start a single service after editing its config
docker-compose restart <service>  # e.g. docker restart zigbee2mqtt
docker-compose logs -f <service>  # tail logs, e.g. docker logs home-assistant --tail 100
docker-compose config             # validate docker-compose.yaml syntax before applying
./scan-secrets.sh                 # git-grep the repo for leaked keys/tokens before committing
```

There is no test suite, linter, or CI in this repo. "Done" means: compose config validates,
the affected container(s) start cleanly, and (for HA/Z2M config changes) the relevant YAML is
valid per that project's schema.

## Architecture

All services run in one `docker-compose.yaml`. Most run with `network_mode: host` (Home Assistant,
Zigbee2MQTT, mosquitto, matter-server, mediamtx, esphome, openwakeword) because Zigbee2MQTT's mDNS
discovery and HA's device integrations need host networking; the rest (mariadb, vscode, wyoming-piper,
wyoming-whisper, duplicati, portainer) run bridged with published ports.

Config for each service lives under `config/<service>/`, bind-mounted into its container so config
survives container recreation:
- `config/home-assistant/` — HA `configuration.yaml`, `automations.yaml`, etc. **Gitignored** (contains
  live secrets/tokens) — do not assume this directory is tracked or that `git diff` will show HA config
  changes.
- `config/zigbee2mqtt/` — Z2M `configuration.yaml` is tracked; runtime state (`database.db`, `state.json`,
  `coordinator_backup.json`, `log/`) is gitignored because it contains Zigbee network keys.
- `config/mosquitto/`, `config/matter-server/` (gitignored), `config/mediamtx/`, `config/esphome/`,
  `config/duplicati/` — per-service config.

Key coupling points:
- Zigbee2MQTT talks to the Sonoff dongle via a `devices:` passthrough (not `volumes:`) to
  `/dev/ttyUSB0`, plus `group_add: ["20"]` (host `dialout` GID) — this combination is required for the
  container to get device permissions; changing one without the other breaks pairing.
  ZHA and Z2M **must never be enabled at the same time** against the same dongle — Z2M is the only
  Zigbee integration in use.
- MQTT-based automations (kitchen/bathroom lights) publish directly to Z2M's MQTT topics rather than
  calling `light.turn_on`, trading HA-side state tracking for lower latency.
- Voice pipeline is Wyoming protocol: `wyoming-whisper` (STT), `wyoming-piper` (TTS, Polish voice
  `pl_PL-gosia-medium`), `wyoming-openwakeword` (wake word `hey_jarvis`) are all separate containers HA
  connects to as integrations, not built into the `homeassistant` container.
- `matter-server` and `portainer` use named external volumes (`matter-server-data`, `portainer_data`)
  rather than bind mounts.
- `duplicati` bind-mounts the whole repo read-only (`.:/source:ro`) plus `./backups` — it's the backup
  mechanism for this host, not an app dependency.

Secrets and per-host values (passwords, `ZIGBEE_ADAPTER_TTY`, `HOST_IP`, `MCP_BEARER_TOKEN`) live in
`.env`, which is gitignored; `.env.example` documents the required keys with placeholder values only.

## Working conventions

- Prefer the simplest change that solves the task; don't refactor untouched services or config.
- Make small, surgical edits to `docker-compose.yaml` / `config/**/*.yaml` — touch only the
  service/section relevant to the task.
- Never read, print, or log the contents of `.env` or any file under `config/home-assistant/` —
  refer to secrets by variable name only (e.g. `HA_MYSQL_PASSWORD`), never by value. Use
  `./scan-secrets.sh` to check before committing if unsure.
- `.local/` is the scratch space for AI notes/task files and is gitignored — don't create scratch
  files elsewhere in the repo.
- Docs worth reading before making changes in a given area:
  - `HA.md` — living operational reference for the HA/Zigbee2MQTT setup (devices, entity IDs,
    automations, troubleshooting steps). Written in Polish.
  - `docs/mcp-setup.md` — how to connect an AI agent to the DevBrain TODO MCP server (the shared
    task board used across tools for this project).
