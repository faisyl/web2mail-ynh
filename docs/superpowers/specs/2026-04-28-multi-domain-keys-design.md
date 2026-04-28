# Multi-Domain Per-Domain HMAC Keys — YunoHost Packaging Design

**Date:** 2026-04-28
**Status:** Approved, awaiting implementation

## Overview

The upstream `web2mail` binary supports per-domain HMAC verification keys via numbered environment variable pairs (`DOMAIN_N` / `WEBHOOK_KEY_N`). This spec covers the YunoHost packaging changes needed to expose and manage those pairs.

The primary domain (from the YunoHost install wizard) continues using the legacy `DOMAIN` + `WEBHOOK_KEY` env vars — no change to install flow or existing installs. Up to 5 additional domains are managed post-install via the YunoHost admin config panel, using fixed field slots so that key values can be masked.

## Upstream env var format (reference)

| Variable | Example | Purpose |
|---|---|---|
| `DOMAIN` | `example.com` | Legacy primary domain |
| `WEBHOOK_KEY` | `abc123` | HMAC key for legacy domain (empty = skip verification) |
| `DOMAIN_N` | `DOMAIN_1=other.net` | Additional domain N (N = 1, 2, 3, …) |
| `WEBHOOK_KEY_N` | `WEBHOOK_KEY_1=xyz` | HMAC key for domain N (empty = skip verification) |

The binary scans numbered pairs sequentially and stops at the first gap (missing `DOMAIN_N`).

## Configuration model

Five fixed domain slots are exposed in the config panel, each consisting of:
- `domain_N` (`type = "string"`, optional) — the domain hostname
- `webhook_key_N` (`type = "password"`, optional) — the HMAC key; leave empty to skip verification for this domain

Slots with an empty `domain_N` are ignored. Slots are written to the env file in order (1–5), skipping empty slots **but stopping at the first empty slot** to preserve the binary's contiguous-numbering requirement.

Example: if `domain_1` and `domain_2` are set but `domain_3` is empty, only `DOMAIN_1`/`WEBHOOK_KEY_1` and `DOMAIN_2`/`WEBHOOK_KEY_2` are written. `domain_4` and `domain_5` are not checked.

The parsed pairs are written to `$data_dir/domain-keys.env`. Systemd loads this via `EnvironmentFile=-__DATA_DIR__/domain-keys.env` (the `-` prefix means the file is silently ignored if absent).

## Config panel fields

```
[webhooks]
name = "Webhook Domains"

  [webhooks.extra_domains]
  name = "Additional domains"

    [webhooks.extra_domains.domain_1]
    type = "string"
    optional = true
    ask = "Domain 1"

    [webhooks.extra_domains.webhook_key_1]
    type = "password"
    optional = true
    ask = "HMAC key for domain 1 (leave empty to skip verification)"

    … repeated for slots 2–5 …
```

## Files changed

### New: `config_panel.toml`

5 pairs of `(domain_N string, webhook_key_N password)` fields under a "Webhook Domains" section. All fields optional, default empty.

### New: `scripts/config`

Standard YunoHost config script. On `apply`:
1. Stores updated settings (handled by YunoHost helpers via `bind = "settings"`)
2. Calls `generate_domain_keys_env`
3. Restarts the systemd service

### Modified: `scripts/_common.sh`

Adds `generate_domain_keys_env()`:
- Iterates slots 1–5; stops at the first empty `domain_N`
- For each non-empty slot writes `DOMAIN_N=…` and `WEBHOOK_KEY_N=…` (empty value if key not set) to `$data_dir/domain-keys.env`
- Sets `chmod 600`, owner `$app:$app` on the env file

### Modified: `conf/systemd.service`

Adds one line after the existing `Environment=` block:

```
EnvironmentFile=-__DATA_DIR__/domain-keys.env
```

### Modified: `scripts/install`

Calls `generate_domain_keys_env` after the settings block. All slots are empty on fresh install, so an empty env file is written.

### Modified: `scripts/upgrade`

Calls `generate_domain_keys_env` after the existing migration block. Existing installs with no slot settings get an empty env file; legacy `DOMAIN`/`WEBHOOK_KEY` path continues working unchanged.

## Data flow

```
YunoHost admin config panel (5 domain/key slot pairs)
  → domain_N / webhook_key_N settings (ynh_app_setting)
  → generate_domain_keys_env()
  → $data_dir/domain-keys.env  (DOMAIN_1=…, WEBHOOK_KEY_1=…, …)
  → systemd EnvironmentFile
  → Go binary loadDomainConfigs()
  → per-domain HMAC resolution on each webhook request
```

## Edge cases

| Scenario | Behaviour |
|---|---|
| All slots empty | Empty env file; binary uses legacy vars only |
| Slot N has domain but empty key | `WEBHOOK_KEY_N=` written (empty); binary skips verification for that domain |
| Slot N is empty, slot N+1 is set | Slot N+1 is not written (stop at first gap); user must fill slots in order |
| Upgrade from existing install | No migration needed; all slot settings absent → empty env file → transparent |

## Security

- `domain-keys.env` is `chmod 600`, owned `$app:$app` — HMAC keys not readable by other system users
- Key fields use `type = "password"` in the config panel — masked in the YunoHost admin UI
- No keys appear in the systemd unit file itself (only in the EnvironmentFile)

## What does not change

- Install wizard parameters
- The primary `DOMAIN` / `WEBHOOK_KEY` env vars and their `__VAR__` substitution
- All upgrade migrations already in `scripts/upgrade`
- Nginx config, logrotate, backup, restore, remove, change_url scripts
