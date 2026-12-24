#!/usr/bin/env bash
set -euo pipefail

if [ ! -f /var/lib/samba/private/sam.ldb ]; then
  rm -f /etc/samba/smb.conf
  samba-tool domain provision \
    --realm=LAB.INTERNAL --domain=LAB --server-role=dc \
    --dns-backend=SAMBA_INTERNAL --use-rfc2307 \
    --adminpass="$ADMIN_PASSWORD"
fi

# Point Kerberos tools straight at this server instead of asking DNS
cat > /etc/krb5.conf <<'KRB'
[libdefaults]
  default_realm = LAB.INTERNAL
  dns_lookup_kdc = false

[realms]
  LAB.INTERNAL = {
    kdc = 127.0.0.1
    admin_server = 127.0.0.1
  }
KRB

exec samba --foreground --no-process-group
