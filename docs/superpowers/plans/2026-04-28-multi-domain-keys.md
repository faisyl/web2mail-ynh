# Multi-Domain Per-Domain HMAC Keys Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a YunoHost config panel with 5 fixed domain/key slots that generate a systemd EnvironmentFile (`domain-keys.env`) consumed by the upstream `web2mail` binary's numbered `DOMAIN_N`/`WEBHOOK_KEY_N` env vars.

**Architecture:** A new `generate_domain_keys_env()` bash helper reads 5 numbered YunoHost app settings (`domain_1`…`domain_5`, `webhook_key_1`…`webhook_key_5`), writes contiguous `DOMAIN_N`/`WEBHOOK_KEY_N` pairs to `$data_dir/domain-keys.env` (stopping at the first empty domain slot), and the systemd service loads that file via `EnvironmentFile=`. The primary domain from the install wizard continues to use the legacy `DOMAIN`/`WEBHOOK_KEY` env vars unchanged. A `config_panel.toml` exposes the slots with password-masked key fields; `scripts/config` re-runs the helper and restarts the service on apply.

**Tech Stack:** Bash, YunoHost helpers v2.1, systemd EnvironmentFile, TOML (YunoHost config panel format)

---

## File Map

| Action | File | Responsibility |
|---|---|---|
| Modify | `scripts/_common.sh` | Add `generate_domain_keys_env()` |
| Modify | `conf/systemd.service` | Add `EnvironmentFile=-__DATA_DIR__/domain-keys.env` |
| Modify | `scripts/install` | Call `generate_domain_keys_env` after settings block |
| Modify | `scripts/upgrade` | Call `generate_domain_keys_env` after migrations block |
| Create | `config_panel.toml` | 5 × (domain string + webhook_key password) fields |
| Create | `scripts/config` | YunoHost config show/apply; apply calls helper + restarts service |

---

## Task 1: Add `generate_domain_keys_env()` to `_common.sh`

**Files:**
- Modify: `scripts/_common.sh`

- [ ] **Step 1.1: Open `scripts/_common.sh` and append the helper function**

Add the following block at the end of the file:

```bash
# Writes DOMAIN_N/WEBHOOK_KEY_N pairs to $data_dir/domain-keys.env from
# the domain_1..5 / webhook_key_1..5 app settings. Stops at the first
# empty domain slot so the binary's contiguous-scan assumption holds.
generate_domain_keys_env() {
    local env_file="$data_dir/domain-keys.env"
    : > "$env_file"
    local i
    for i in 1 2 3 4 5; do
        local domain
        domain=$(ynh_app_setting_get --app="$app" --key="domain_$i")
        [ -z "$domain" ] && break
        local key
        key=$(ynh_app_setting_get --app="$app" --key="webhook_key_$i")
        printf 'DOMAIN_%s=%s\nWEBHOOK_KEY_%s=%s\n' "$i" "$domain" "$i" "$key" >> "$env_file"
    done
    chmod 600 "$env_file"
    chown "$app:$app" "$env_file"
}
```

- [ ] **Step 1.2: Verify syntax**

```bash
bash -n scripts/_common.sh
```

Expected: no output (clean).

- [ ] **Step 1.3: Commit**

```bash
git add scripts/_common.sh
git commit -m "feat: add generate_domain_keys_env() helper to _common.sh"
```

---

## Task 2: Add EnvironmentFile to systemd service template

**Files:**
- Modify: `conf/systemd.service`

- [ ] **Step 2.1: Open `conf/systemd.service` and add the EnvironmentFile line**

Insert after the last existing `Environment=` line (currently `Environment="SMTP_SKIP_VERIFY=__SMTP_SKIP_VERIFY__"`):

```ini
EnvironmentFile=-__DATA_DIR__/domain-keys.env
```

The full `[Service]` block should look like:

```ini
[Service]
Type=simple
User=__APP__
Group=__APP__
WorkingDirectory=__INSTALL_DIR__/
Environment="PORT=__PORT__"
Environment="DOMAIN=__DOMAIN__"
Environment="PATH_URL=__PATH__"
Environment="WEBHOOK_KEY=__WEBHOOK_KEY__"
Environment="SENDMAIL_PATH=/usr/sbin/sendmail"
Environment="BACKEND_TYPE=__BACKEND_TYPE__"
Environment="SMTP_HOST=__SMTP_HOST__"
Environment="SMTP_PORT=__SMTP_PORT__"
Environment="SMTP_USER=__SMTP_USER__"
Environment="SMTP_PASS=__SMTP_PASS__"
Environment="SMTP_SKIP_VERIFY=__SMTP_SKIP_VERIFY__"
EnvironmentFile=-__DATA_DIR__/domain-keys.env
ExecStart=__INSTALL_DIR__/bin/__APP__
```

The `-` prefix before the path tells systemd to silently ignore the file if it does not exist.

- [ ] **Step 2.2: Commit**

```bash
git add conf/systemd.service
git commit -m "feat: load per-domain keys from EnvironmentFile in systemd service"
```

---

## Task 3: Call helper in `scripts/install`

**Files:**
- Modify: `scripts/install`

- [ ] **Step 3.1: Open `scripts/install` and add the helper call**

Add `generate_domain_keys_env` immediately after the settings block (after the last `ynh_app_setting_set` call, before the Postfix check). The settings block ends at line 19 (`ynh_app_setting_set --app="$app" --key=smtp_skip_verify ...`). Insert:

```bash
#=================================================
# GENERATE DOMAIN KEYS ENV FILE
#=================================================
generate_domain_keys_env
```

- [ ] **Step 3.2: Verify syntax**

```bash
bash -n scripts/install
```

Expected: no output (clean).

- [ ] **Step 3.3: Commit**

```bash
git add scripts/install
git commit -m "feat: generate domain-keys.env on install"
```

---

## Task 4: Call helper in `scripts/upgrade`

**Files:**
- Modify: `scripts/upgrade`

- [ ] **Step 4.1: Open `scripts/upgrade` and add the helper call**

Add `generate_domain_keys_env` after the existing migration blocks (after the `smtp_skip_verify` default migration, before the `STOP SYSTEMD SERVICE` section). Insert:

```bash
#=================================================
# GENERATE DOMAIN KEYS ENV FILE
#=================================================
generate_domain_keys_env
```

- [ ] **Step 4.2: Verify syntax**

```bash
bash -n scripts/upgrade
```

Expected: no output (clean).

- [ ] **Step 4.3: Commit**

```bash
git add scripts/upgrade
git commit -m "feat: regenerate domain-keys.env on upgrade"
```

---

## Task 5: Create `config_panel.toml`

**Files:**
- Create: `config_panel.toml`

- [ ] **Step 5.1: Create `config_panel.toml` at the repo root**

```toml
version = "1.0"

[main]
name = "Webhook Domains"

    [main.extra_domains]
    name = "Additional domains"

        [main.extra_domains.domain_1]
        ask.en = "Domain 1"
        type = "string"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.webhook_key_1]
        ask.en = "HMAC key for domain 1 (leave empty to skip verification)"
        type = "password"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.domain_2]
        ask.en = "Domain 2"
        type = "string"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.webhook_key_2]
        ask.en = "HMAC key for domain 2 (leave empty to skip verification)"
        type = "password"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.domain_3]
        ask.en = "Domain 3"
        type = "string"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.webhook_key_3]
        ask.en = "HMAC key for domain 3 (leave empty to skip verification)"
        type = "password"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.domain_4]
        ask.en = "Domain 4"
        type = "string"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.webhook_key_4]
        ask.en = "HMAC key for domain 4 (leave empty to skip verification)"
        type = "password"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.domain_5]
        ask.en = "Domain 5"
        type = "string"
        optional = true
        default = ""
        bind = "settings"

        [main.extra_domains.webhook_key_5]
        ask.en = "HMAC key for domain 5 (leave empty to skip verification)"
        type = "password"
        optional = true
        default = ""
        bind = "settings"
```

- [ ] **Step 5.2: Commit**

```bash
git add config_panel.toml
git commit -m "feat: add config panel with 5 domain/key slots"
```

---

## Task 6: Create `scripts/config`

**Files:**
- Create: `scripts/config`

- [ ] **Step 6.1: Create `scripts/config`**

```bash
#!/bin/bash

source /usr/share/yunohost/helpers
source _common.sh

ynh_app_config_apply() {
    generate_domain_keys_env
    ynh_systemctl --service="$app" --action="restart" --log_path="/var/log/$app/$app.log"
}

ynh_app_config_run $1
```

- [ ] **Step 6.2: Make it executable**

```bash
chmod +x scripts/config
```

- [ ] **Step 6.3: Verify syntax**

```bash
bash -n scripts/config
```

Expected: no output (clean).

- [ ] **Step 6.4: Commit**

```bash
git add scripts/config
git commit -m "feat: add config script with apply hook for domain-keys.env"
```

---

## Task 7: Final lint

- [ ] **Step 7.1: Run packaging lint**

```bash
task lint
```

Review any warnings or errors and fix before merging. Common issues to watch for:
- Unexpected keys in `config_panel.toml` (YunoHost version mismatch)
- Missing or extra sections

- [ ] **Step 7.2: Manually verify env file output**

On a test install, after setting `domain_1=test.example.com` and `webhook_key_1=mysecret` via the config panel, confirm:

```bash
cat /home/yunohost.app/<app>/domain-keys.env
# Expected:
# DOMAIN_1=test.example.com
# WEBHOOK_KEY_1=mysecret

stat -c "%a %U:%G" /home/yunohost.app/<app>/domain-keys.env
# Expected: 600 <app>:<app>
```

- [ ] **Step 7.3: Verify binary picks up the vars**

```bash
sudo journalctl -u <app> --no-pager | grep -E "Domain:|Legacy"
# Expected line like:
# Domain: test.example.com (key configured: true)
```
