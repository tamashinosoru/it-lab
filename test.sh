#!/usr/bin/env bash
# Builds the domain controller and checks that it really works.
set -euo pipefail
dc() { docker compose exec -T dc bash -c "$1"; }

docker compose down -v --remove-orphans
docker compose up -d --build --wait

echo "1. DNS finds the domain controller"
dc 'host -t SRV _ldap._tcp.lab.internal 127.0.0.1'

echo "2. Kerberos accepts the administrator login"
dc 'echo "$ADMIN_PASSWORD" | kinit Administrator@LAB.INTERNAL && klist'

echo "3. A new employee can be created and can log in"
dc 'samba-tool user create jdoe "New-Hire-Passw0rd!"'
dc 'smbclient //localhost/netlogon -U "jdoe%New-Hire-Passw0rd!" -c ls'

sql() { docker compose exec -T db mariadb -ufiem -plab-db-only fiem -N "$@"; }

echo "4. Help desk installs itself (first run takes a few minutes)"
for i in $(seq 120); do
  [ "$(sql -e "SELECT COUNT(*) FROM glpi_users WHERE name='glpi'" 2>/dev/null || true)" = "1" ] && break
  if [ "$i" = 120 ]; then echo "Help desk did not finish installing"; exit 1; fi
  sleep 5
done

echo "5. Help desk: replace the default admin password and disable the other default accounts"
hash=$(docker compose exec -T fiem php -r 'echo password_hash($argv[1], PASSWORD_BCRYPT);' -- "${ADMIN_PASSWORD:-Lab-Only-Passw0rd!}")
sql <<SQL
UPDATE glpi_users SET name='fiem', password='$hash' WHERE name='glpi';
UPDATE glpi_users SET is_active=0 WHERE name IN ('tech','normal','post-only');
UPDATE glpi_configs SET value='1' WHERE context='core' AND name IN ('enable_api','enable_api_login_credentials');
SQL

echo "6. Monitoring sees the help desk and the domain controller"
docker compose exec -T kuma node /lab/setup.js

echo "7. Onboarding creates working accounts"
helpdesk() { docker compose exec -T fiem php /lab/api.php status "$1"; }
login() { docker compose exec -T dc smbclient //localhost/netlogon -U "$1%$2" -c ls 2>&1; }
out=$(bash onboard.sh asmith Alice Smith Sales)
echo "$out"
temp=${out##*: }
docker compose exec -T dc samba-tool group listmembers Sales | grep -qx asmith
[ "$(helpdesk asmith)" = "active" ]
# The right temporary password is accepted, but must be changed first
grep -q NT_STATUS_PASSWORD_MUST_CHANGE <<<"$(login asmith "$temp" || true)"

echo "8. Offboarding shuts the accounts off"
bash offboard.sh asmith
grep -q NT_STATUS_ACCOUNT_DISABLED <<<"$(login asmith "$temp" || true)"
[ "$(helpdesk asmith)" = "disabled" ]
if docker compose exec -T dc samba-tool group listmembers Sales | grep -qx asmith; then echo "Still in Sales"; exit 1; fi

echo "ALL CHECKS PASSED"
