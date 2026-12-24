#!/usr/bin/env bash
# Breaks something in the lab so you can practise finding and fixing it.
#   bash chaos.sh          break something at random
#   bash chaos.sh check    test whether your fix worked
#   bash chaos.sh hint     get a nudge
#   bash chaos.sh answer   give up and see the cause and fix
set -euo pipefail
cd "$(dirname "$0")"
state=.chaos                 # remembers the current fault
known='New-Hire-Passw0rd!'   # password of the practice employee, jdoe

quiet()  { "$@" >/dev/null 2>&1; }
samba()  { docker compose exec -T dc samba-tool "$@"; }
login()  { quiet docker compose exec -T dc smbclient //localhost/netlogon -U "jdoe%$1" -c ls; }
web()    { quiet docker compose exec -T kuma node -e "fetch('http://glpi/').then(r=>process.exit(r.ok?0:1),()=>process.exit(1))"; }
db_up()  { quiet docker compose exec -T db healthcheck.sh --connect; }

prepare() {   # start from a healthy lab with a working jdoe account
  quiet docker compose up -d --wait || { echo "The lab is not healthy. Run: bash test.sh"; exit 1; }
  quiet samba user show jdoe || quiet samba user create jdoe "$known"
  quiet samba user enable jdoe
  quiet samba user setexpiry jdoe --noexpiry
  quiet samba user setpassword jdoe --newpassword="$known"
}

inject() {
  case $1 in
    1) quiet docker compose stop glpi ;;
    2) quiet docker compose stop db ;;
    3) quiet docker compose stop dc ;;
    4) quiet samba user disable jdoe ;;
    5) quiet samba user setpassword jdoe --newpassword="Forgotten-$RANDOM-Aa!" ;;
    6) quiet samba user setexpiry jdoe --days=0 ;;
  esac
}

report() {
  case $1 in
    1) echo '"The help desk page will not load."' ;;
    2) echo '"The help desk shows an error and nobody can use it."' ;;
    3) echo '"Nobody in the office can log in."' ;;
    4|6) echo "\"This is John Doe (jdoe). I can't log in, but my password ($known) has not changed.\"" ;;
    5) echo '"This is John Doe (jdoe). I forgot my password. Please set it to Reset-Me-2026!"' ;;
  esac
}

hint() {
  case $1 in
    1|2|3) echo "Check which containers are running: docker compose ps -a" ;;
    4|5|6) echo "Try the login and read the NT_STATUS error: docker compose exec dc smbclient //localhost/netlogon -U jdoe -c ls"
           echo "Look at the account: docker compose exec dc samba-tool user show jdoe" ;;
  esac
}

answer() {
  case $1 in
    1) echo "Cause: the help desk container was stopped. Fix: docker compose start glpi" ;;
    2) echo "Cause: the database was stopped. Fix: docker compose start db" ;;
    3) echo "Cause: the domain controller was stopped. Fix: docker compose start dc" ;;
    4) echo "Cause: the account was disabled. Fix: docker compose exec dc samba-tool user enable jdoe" ;;
    5) echo "Cause: forgotten password. Fix: docker compose exec dc samba-tool user setpassword jdoe --newpassword='Reset-Me-2026!'" ;;
    6) echo "Cause: the account had expired. Fix: docker compose exec dc samba-tool user setexpiry jdoe --noexpiry" ;;
  esac
}

healthy() {
  case $1 in
    1) web ;;
    2) db_up && web ;;
    3|4|6) login "$known" ;;
    5) login 'Reset-Me-2026!' ;;
  esac
}

current() { [ -f $state ] || { echo "Nothing is broken. Run: bash chaos.sh"; exit 1; }; cat $state; }

case ${1:-break} in
  break)
    [ -f $state ] && { echo "A fault is already active. Fix it, then run: bash chaos.sh check"; exit 1; }
    n=${2:-$((RANDOM % 6 + 1))}
    [[ $n =~ ^[1-6]$ ]] || { echo "Fault number must be 1 to 6"; exit 1; }
    prepare
    inject "$n"
    echo "$n" > $state
    echo "Something broke. A user reports:"
    report "$n"
    echo "Investigate, fix it, then run: bash chaos.sh check" ;;
  check)
    n=$(current)
    for _ in $(seq 12); do
      if healthy "$n"; then rm $state; echo "FIXED. Now write it up: copy kb/TEMPLATE.md"; exit 0; fi
      sleep 5
    done
    echo "Still broken. Try: bash chaos.sh hint"; exit 1 ;;
  hint)   n=$(current); hint "$n" ;;
  answer) n=$(current); answer "$n" ;;
  *) echo "Usage: bash chaos.sh [break|check|hint|answer]"; exit 1 ;;
esac
