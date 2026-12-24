#!/usr/bin/env bash
# A guided tour of the lab in plain English. Run "bash test.sh" once first.
# Press Enter to move to the next step.
set -euo pipefail
cd "$(dirname "$0")"

say()   { printf '\n\033[1;36m%s\033[0m\n' "$@"; }
pause() { read -rp "   [press Enter]" _; }
login() {   # try to sign in as the new employee and show what the domain says
  docker compose exec -T dc smbclient //localhost/netlogon -U "$user%$password" -c ls 2>&1 | head -3 || true
}

docker compose up -d --wait >/dev/null 2>&1 || { echo "The lab is not healthy. Run: bash test.sh"; exit 1; }
# If the tour is interrupted during the outage, bring the help desk back
trap 'docker compose start glpi >/dev/null 2>&1 || true' EXIT

user="dana$((RANDOM % 900 + 100))"

say "1. THE COMPANY. These are the servers a small office relies on." \
    "   Open the home page (port 8000) to see them all."
docker compose ps --format 'table {{.Service}}\t{{.Status}}'
pause

say "2. A NEW HIRE. Dana Demo joins Sales. One command sets her up."
out=$(bash onboard.sh "$user" Dana Demo Sales)
echo "$out"
password=${out##*: }
say "   She now has a login, a department, a help desk account and a ticket." \
    "   See the ticket in the help desk (port 8080) under Assistance > Tickets."
pause

say "3. SECURITY. Her temporary password works only until she picks her own." \
    "   PASSWORD_MUST_CHANGE below means the password was right and a new one is required."
login
pause

say "4. A PROBLEM. Dana calls: 'I can't log in.' (We disable her account to cause it.)"
docker compose exec -T dc samba-tool user disable "$user"
login
say "   The error says ACCOUNT_DISABLED, so we know the cause. We turn the account back on."
docker compose exec -T dc samba-tool user enable "$user"
login
pause

say "5. AN OUTAGE. The help desk server stops."
docker compose stop glpi >/dev/null 2>&1
say "   Wait about 30 seconds, then look at the home page and monitoring (port 3001): both show it down."
pause
docker compose start glpi >/dev/null 2>&1
say "   Restarted. Within a minute both show it running again."
pause

say "6. GOODBYE. Dana leaves the company. One command removes her access."
bash offboard.sh "$user"
login
say "   ACCOUNT_DISABLED: she can no longer get in, but her history is kept." \
    "" \
    "That is the whole job: set people up, keep services running, fix problems, remove access."
