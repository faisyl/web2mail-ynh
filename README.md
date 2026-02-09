# web2mail for YunoHost

A webhook to SMTP/Sendmail bridge specifically for forwardemail.net to deliver emails via an HTTP reverse proxy like nginx or cloudflared.

## Overview

**web2mail** provides a universal webhook endpoint for services like ForwardEmail.net. It receives email data as a JSON payload, reconstructs it into a proper RFC 5322 compliant email (with full MIME support for HTML and attachments), and relays it via your choice of backend: local Postfix (sendmail) or remote SMTP.

This repository contains the YunoHost packaging for the [web2mail Go application](https://github.com/faisyl/web2mail).

## Features

- ✅ **Slick Landing Page** with real-time status and configuration details
- ✅ **Multiple Backends**: Support for local `sendmail` or remote `SMTP`
- ✅ **Full MIME support**: Handles plain text, HTML, and complex attachments
- ✅ **HMAC Security**: Signature verification for secure webhook processing
- ✅ **YunoHost Integrated**: Standard v2 packaging, systemd service, and portal icon
- ✅ **Automated Updates**: Fetches pre-built binaries from the core project releases

## Installation on YunoHost

### From Command Line

```bash
yunohost app install https://github.com/faisyl/web2mail-ynh
```

### Configuration

During installation/upgrade, you can configure:
- **Webhook Key**: For HMAC signature verification.
- **Delivery Backend**: Choose between `sendmail` (default) or `SMTP`.
- **SMTP Settings**: Host, Port, Credentials, and TLS SkipVerify options.

## License

MIT License - see LICENSE file
