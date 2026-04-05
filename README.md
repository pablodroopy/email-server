# Email Server (Podman Compose)

Stack: **Postfix + Dovecot + Rspamd + ClamAV + Fail2ban** via [docker-mailserver](https://docker-mailserver.github.io/docker-mailserver/) + **Roundcube** webmail + **MariaDB**.

## Quick Start

### 1. Prerequisites

```bash
# Fedora / RHEL
sudo dnf install podman podman-compose

# Debian / Ubuntu
sudo apt install podman podman-compose
```

### 2. Configure

```bash
cp .env.example .env
# Edit .env — set MAIL_DOMAIN, MAIL_HOSTNAME, and all passwords
nano .env
```

### 3. Obtain SSL Certificate (Let's Encrypt)

> Port 80 must be reachable from the internet.

```bash
chmod +x scripts/setup-certs.sh
./scripts/setup-certs.sh
```

Or place existing PEM files in `data/certs/`:
- `fullchain.pem`
- `privkey.pem`

### 4. Start the stack

```bash
podman-compose up -d
```

### 5. Create your first mailbox

```bash
chmod +x scripts/manage-email.sh
./scripts/manage-email.sh adduser admin@example.com 'securepassword'
```

### 6. Generate DKIM keys

```bash
./scripts/manage-email.sh gendkim
./scripts/manage-email.sh showdkim
# → Copy the TXT record to your DNS
```

---

## DNS Records Required

| Type | Name | Value |
|------|------|-------|
| A | `mail` | `<your-server-IP>` |
| MX | `@` | `mail.example.com` (priority 10) |
| TXT | `@` | `v=spf1 mx ~all` |
| TXT | `mail._domainkey` | *(output of `showdkim`)* |
| TXT | `_dmarc` | `v=DMARC1; p=quarantine; rua=mailto:postmaster@example.com` |
| PTR | `<your-IP>` | `mail.example.com` *(set at your hosting provider)* |

---

## Ports

| Port | Protocol | Description |
|------|----------|-------------|
| 25   | SMTP     | Inbound mail from internet |
| 465  | SMTPS    | Client submission (implicit TLS) |
| 587  | Submission | Client submission (STARTTLS) |
| 993  | IMAPS    | IMAP over TLS |
| 995  | POP3S    | POP3 over TLS (optional) |
| 8080 | HTTP     | Roundcube webmail |

---

## User Management

```bash
# Add mailbox
./scripts/manage-email.sh adduser user@example.com password

# List mailboxes
./scripts/manage-email.sh listusers

# Change password
./scripts/manage-email.sh passwd user@example.com newpassword

# Delete mailbox
./scripts/manage-email.sh deluser user@example.com

# Add alias
./scripts/manage-email.sh addalias postmaster@example.com admin@example.com

# Set quota (e.g. 2 GB)
./scripts/manage-email.sh setquota user@example.com 2G
```

---

## Email Client Settings

| Setting | Value |
|---------|-------|
| IMAP server | `mail.example.com:993` (SSL/TLS) |
| SMTP server | `mail.example.com:587` (STARTTLS) |
| Username | Full email address |
| Password | As set with `manage-email.sh` |

---

## Operations

```bash
# View logs
podman-compose logs -f mailserver

# Restart mail server only
podman-compose restart mailserver

# Stop everything
podman-compose down

# Stop and remove volumes (destructive!)
podman-compose down -v
```

## Structure

```
.
├── compose.yml                        # Podman Compose stack
├── .env                               # Your local config (git-ignored)
├── .env.example                       # Template
├── config/
│   └── docker-mailserver/
│       ├── postfix-accounts.cf        # Virtual mailboxes
│       ├── postfix-virtual.cf         # Aliases
│       └── opendkim/keys/             # DKIM keys (auto-generated)
├── data/
│   ├── certs/                         # TLS certificates
│   ├── mail/                          # Mail storage (git-ignored)
│   └── logs/                          # Mail logs (git-ignored)
└── scripts/
    ├── manage-email.sh                # User/alias/DKIM management
    └── setup-certs.sh                 # Let's Encrypt helper
```
