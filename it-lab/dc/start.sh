#!/usr/bin/env bash
set -euo pipefail

if [ ! -f /var/lib/samba/private/sam.ldb ]; then
  rm -f /etc/samba/smb.conf
  samba-tool domain provision \
    --realm=LAB.INTERNAL --domain=LAB --server-role=dc \
    --dns-backend=SAMBA_INTERNAL --use-rfc2307 \
    --adminpass="$ADMIN_PASSWORD"
  cp /var/lib/samba/private/krb5.conf /etc/krb5.conf
fi

exec samba --foreground --no-process-group
