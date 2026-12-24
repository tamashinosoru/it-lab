#!/usr/bin/env bash
# Builds the domain controller and checks that it really works.
set -euo pipefail
dc() { docker compose exec -T dc bash -c "$1"; }

docker compose down -v
docker compose up -d --build --wait

echo "1. DNS finds the domain controller"
dc 'host -t SRV _ldap._tcp.lab.internal 127.0.0.1'

echo "2. Kerberos accepts the administrator login"
dc 'echo "$ADMIN_PASSWORD" | kinit Administrator@LAB.INTERNAL && klist'

echo "3. A new employee can be created and can log in"
dc 'samba-tool user create jdoe "New-Hire-Passw0rd!"'
dc 'smbclient //localhost/netlogon -U "jdoe%New-Hire-Passw0rd!" -c ls'

echo "ALL CHECKS PASSED"
