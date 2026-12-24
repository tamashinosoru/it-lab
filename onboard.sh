#!/usr/bin/env bash
# Creates a new employee's domain account, help desk account and onboarding ticket.
# Usage: bash onboard.sh asmith Alice Smith Sales
set -euo pipefail
if [ $# -ne 4 ]; then echo "Usage: bash onboard.sh USERNAME FIRST LAST DEPARTMENT"; exit 1; fi
user=$1 first=$2 last=$3 dept=$4

[[ $user =~ ^[a-z][a-z0-9._-]{1,19}$ ]] || { echo "Username: 2-20 lowercase letters, digits, . _ -"; exit 1; }
case $dept in IT|Sales|HR|Finance) ;; *) echo "Department must be IT, Sales, HR or Finance"; exit 1 ;; esac

# Random temporary password; the domain makes the employee change it at first login
password="Tmp-$(openssl rand -hex 6)-Aa1"
dc() { docker compose exec -T dc samba-tool "$@"; }

echo "Onboarding $first $last ($user, $dept)"
dc user create "$user" "$password" --given-name="$first" --surname="$last" --must-change-at-next-login
dc group show "$dept" >/dev/null 2>&1 || dc group add "$dept"
dc group addmembers "$dept" "$user"
docker compose exec -T -e NEW_PASSWORD="$password" glpi php /lab/api.php onboard "$user" "$first" "$last" "$dept"
echo "Done. Temporary password (give it to the employee once): $password"
