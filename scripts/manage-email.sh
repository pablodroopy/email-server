#!/usr/bin/env bash
# ============================================================
# Email server management helper
# Wraps docker-mailserver's setup.sh commands
# Usage: ./scripts/manage-email.sh <command> [args]
# ============================================================
set -euo pipefail

CONTAINER="mailserver"
SETUP="podman exec -ti ${CONTAINER} setup"

usage() {
  cat <<EOF
Usage: $0 <command> [args]

User management:
  adduser   <email> <password>   Create a new mailbox
  deluser   <email>              Delete a mailbox
  passwd    <email> <password>   Change password
  listusers                      List all mailboxes

Alias management:
  addalias  <alias> <target>     Add an email alias
  delalias  <alias>              Remove an alias
  listaliases                    List all aliases

DKIM:
  gendkim                        Generate DKIM keys for all domains
  showdkim                       Show DKIM public key (add to DNS)

Relay:
  addrelay  <domain> <host>      Add domain-specific relay
  delrelay  <domain>             Remove relay for domain

Quota:
  setquota  <email> <size>       Set mailbox quota (e.g. 1G, 500M)
  delquota  <email>              Remove quota limit

Examples:
  $0 adduser admin@example.com securepassword
  $0 addalias postmaster@example.com admin@example.com
  $0 gendkim
  $0 showdkim
EOF
}

require_running() {
  if ! podman ps --format '{{.Names}}' | grep -q "^${CONTAINER}$"; then
    echo "Error: Container '${CONTAINER}' is not running." >&2
    echo "Start the stack with: podman-compose up -d" >&2
    exit 1
  fi
}

cmd="${1:-help}"
shift || true

case "$cmd" in
  adduser)
    require_running
    [[ $# -lt 2 ]] && { echo "Usage: $0 adduser <email> <password>"; exit 1; }
    ${SETUP} email add "$1" "$2"
    echo "Mailbox created: $1"
    ;;
  deluser)
    require_running
    [[ $# -lt 1 ]] && { echo "Usage: $0 deluser <email>"; exit 1; }
    ${SETUP} email del "$1"
    echo "Mailbox deleted: $1"
    ;;
  passwd)
    require_running
    [[ $# -lt 2 ]] && { echo "Usage: $0 passwd <email> <password>"; exit 1; }
    ${SETUP} email update "$1" "$2"
    echo "Password updated for: $1"
    ;;
  listusers)
    require_running
    ${SETUP} email list
    ;;
  addalias)
    require_running
    [[ $# -lt 2 ]] && { echo "Usage: $0 addalias <alias> <target>"; exit 1; }
    ${SETUP} alias add "$1" "$2"
    echo "Alias added: $1 -> $2"
    ;;
  delalias)
    require_running
    [[ $# -lt 1 ]] && { echo "Usage: $0 delalias <alias>"; exit 1; }
    ${SETUP} alias del "$1"
    echo "Alias removed: $1"
    ;;
  listaliases)
    require_running
    ${SETUP} alias list
    ;;
  gendkim)
    require_running
    ${SETUP} config dkim
    echo ""
    echo "DKIM keys generated. Add the DNS TXT record shown above."
    echo "Run '$0 showdkim' to display it again."
    ;;
  showdkim)
    require_running
    domain="${1:-}"
    if [[ -n "$domain" ]]; then
      podman exec "${CONTAINER}" cat "/tmp/docker-mailserver/opendkim/keys/${domain}/mail.txt" 2>/dev/null \
        || echo "No DKIM key found for ${domain}"
    else
      find "$(pwd)/config/docker-mailserver/opendkim/keys" -name "mail.txt" -exec cat {} \; 2>/dev/null \
        || echo "No DKIM keys found. Run '$0 gendkim' first."
    fi
    ;;
  addrelay)
    require_running
    [[ $# -lt 2 ]] && { echo "Usage: $0 addrelay <domain> <host>"; exit 1; }
    ${SETUP} relay add-domain "$1" "$2"
    echo "Relay added for domain: $1 -> $2"
    ;;
  delrelay)
    require_running
    [[ $# -lt 1 ]] && { echo "Usage: $0 delrelay <domain>"; exit 1; }
    ${SETUP} relay del-domain "$1"
    echo "Relay removed for domain: $1"
    ;;
  setquota)
    require_running
    [[ $# -lt 2 ]] && { echo "Usage: $0 setquota <email> <size>"; exit 1; }
    ${SETUP} quota set "$1" "$2"
    echo "Quota set for $1: $2"
    ;;
  delquota)
    require_running
    [[ $# -lt 1 ]] && { echo "Usage: $0 delquota <email>"; exit 1; }
    ${SETUP} quota del "$1"
    echo "Quota removed for: $1"
    ;;
  help|--help|-h)
    usage
    ;;
  *)
    echo "Unknown command: $cmd"
    echo ""
    usage
    exit 1
    ;;
esac
