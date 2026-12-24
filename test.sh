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

sql() { docker compose exec -T db mariadb -uglpi -plab-db-only glpi -N "$@"; }

echo "4. Help desk installs itself (first run takes a few minutes)"
for i in $(seq 120); do
  [ "$(sql -e "SELECT COUNT(*) FROM glpi_users WHERE name='glpi'" 2>/dev/null || true)" = "1" ] && break
  if [ "$i" = 120 ]; then echo "Help desk did not finish installing"; exit 1; fi
  sleep 5
done

echo "5. Help desk: replace the default admin password and disable the other default accounts"
hash=$(docker compose exec -T glpi php -r 'echo password_hash($argv[1], PASSWORD_BCRYPT);' -- "${ADMIN_PASSWORD:-Lab-Only-Passw0rd!}")
sql <<SQL
UPDATE glpi_users SET password='$hash' WHERE name='glpi';
UPDATE glpi_users SET is_active=0 WHERE name IN ('tech','normal','post-only');
SQL

echo "6. Monitoring sees the help desk and the domain controller"
docker compose exec -T kuma node /lab/setup.js

echo "ALL CHECKS PASSED"
