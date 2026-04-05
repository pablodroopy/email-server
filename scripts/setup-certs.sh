#!/usr/bin/env bash
# ============================================================
# Obtain/renew Let's Encrypt certificates using Certbot
# Run this BEFORE starting the mail server stack
# ============================================================
set -euo pipefail

# Load .env
if [[ -f "$(dirname "$0")/../.env" ]]; then
  # shellcheck disable=SC1091
  set -a; source "$(dirname "$0")/../.env"; set +a
fi

DOMAIN="${MAIL_DOMAIN:-example.com}"
HOSTNAME="${MAIL_HOSTNAME:-mail.example.com}"
CERT_DIR="$(dirname "$0")/../data/certs"

echo "==> Requesting certificate for: ${HOSTNAME} (${DOMAIN})"
echo "==> Output directory: ${CERT_DIR}"

# Ensure certbot is available
if ! command -v certbot &>/dev/null; then
  echo "Error: certbot is not installed." >&2
  echo "Install it with: sudo dnf install certbot   # Fedora/RHEL" >&2
  echo "                  sudo apt install certbot   # Debian/Ubuntu" >&2
  exit 1
fi

# Request cert (port 80 must be open)
sudo certbot certonly \
  --standalone \
  --non-interactive \
  --agree-tos \
  --email "postmaster@${DOMAIN}" \
  -d "${HOSTNAME}" \
  --cert-path "${CERT_DIR}/cert.pem" \
  --key-path "${CERT_DIR}/privkey.pem" \
  --fullchain-path "${CERT_DIR}/fullchain.pem" \
  --chain-path "${CERT_DIR}/chain.pem"

echo ""
echo "==> Certificate obtained. Files in: ${CERT_DIR}"
echo "==> You can now start the stack: podman-compose up -d"
