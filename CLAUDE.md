# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Repo Is

YunoHost v2 packaging for the [web2mail](https://github.com/faisyl/web2mail) Go application. The app is a webhook-to-email bridge: it receives JSON payloads (e.g. from ForwardEmail.net), reconstructs RFC 5322 emails, and relays them via sendmail or SMTP.

**Naming note**: The manifest uses `id = "forwardemail-webhook"` and `name = "forwardingress"`, but the upstream binary project is called `web2mail`. These refer to the same thing.

## Commands

```bash
task lint          # Lint YunoHost packaging (requires yunohost CLI)
task test-install  # Install the app locally (requires a live YunoHost environment)
```

## Architecture

This package contains no application code — it only packages a pre-built Go binary fetched from GitHub releases. The key moving parts:

- **`manifest.toml`** — Defines install parameters (webhook_key, backend_type, smtp_*), resource requirements (port, install_dir, data_dir, system_user), and supported architectures (amd64, arm64, armhf).
- **`scripts/_common.sh`** — Contains `install_web2mail_binary()`, which maps YunoHost arch names to GoReleaser tarball names and downloads the binary to `$install_dir/bin/$app`.
- **`scripts/install`** and **`scripts/upgrade`** — Standard YunoHost lifecycle scripts. Both call `install_web2mail_binary`, apply systemd/nginx/logrotate configs via `ynh_config_add_*` helpers, and add the app user to the `postdrop` group for sendmail access.
- **`conf/systemd.service`** — Template with `__PLACEHOLDER__` variables (substituted by YunoHost helpers at install/upgrade time). All app configuration is passed to the Go binary as environment variables: `PORT`, `WEBHOOK_KEY`, `BACKEND_TYPE`, `SMTP_*`, etc.
- **`conf/nginx.conf`** — Nginx location block that proxies `__PATH__/` to `127.0.0.1:__PORT__`.

## Configuration Flow

Install parameters → stored as YunoHost app settings → `__VAR__` tokens in `conf/` templates are substituted at deploy time → environment variables injected into the Go process via systemd.

## Upgrade Migrations

The `scripts/upgrade` file contains data migrations that must be preserved: renaming `webhook_secret` → `webhook_key`, and backfilling defaults for `backend_type` and `smtp_skip_verify` on existing installs.

## YunoHost Helpers v2.1 Notes

- **No `ynh_arch`** — use `dpkg --print-architecture` instead.
- **No `ynh_secure_remove`** — use `ynh_safe_rm` instead.
- **No `ynh_download_check_unpack`** — use `curl --silent --location <url> | tar --extract --gzip --directory=<dir>`.

## Sandboxing Note

The systemd service intentionally disables several hardening options (`NoNewPrivileges=false`, `ProtectSystem=false`, etc.) because sendmail/postdrop requires setgid access. This is deliberate, not an oversight.
