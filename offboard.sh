#!/usr/bin/env bash
# Disables a departing employee's accounts, removes their groups and opens a ticket.
# Accounts are disabled, not deleted, so their history is kept.
# Usage: bash offboard.sh asmith
set -euo pipefail
if [ $# -ne 1 ]; then echo "Usage: bash offboard.sh USERNAME"; exit 1; fi
user=$1
case ${user,,} in administrator|admin|fiem|glpi|krbtgt|guest) echo "Refusing to offboard a system account"; exit 1 ;; esac
dc() { docker compose exec -T dc samba-tool "$@"; }

echo "Offboarding $user"
dc user disable "$user"
for group in IT Sales HR Finance; do
  if dc group listmembers "$group" 2>/dev/null | grep -qx "$user"; then
    dc group removemembers "$group" "$user"
  fi
done
docker compose exec -T fiem php /lab/api.php offboard "$user"
echo "Done."
