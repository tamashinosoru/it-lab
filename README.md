# IT Lab: a small company network that runs on demand

Status: stage 4 of 4 (adds troubleshooting practice and knowledge base).

## Run it
1. On GitHub: Code > Codespaces > Create codespace.
2. In the terminal: `bash test.sh`
3. Open the **Ports** tab: 8080 is the help desk (user `glpi`), 3001 is monitoring (user `admin`). Keep both ports private.
4. When finished: `docker compose down`, then stop the codespace.

Both use the lab admin password from `compose.yaml`. The passwords here are throwaway lab values. Do not reuse them anywhere.

## See it in action
After `bash test.sh`, open port 8000 for the home page, then run `bash demo.sh` for a guided tour. [WALKTHROUGH.md](WALKTHROUGH.md) explains each part in plain English.

## New and departing employees
After `bash test.sh` has set up the lab:

- `bash onboard.sh bjones Ben Jones IT` creates the domain account, department group, help desk account and ticket.
- `bash offboard.sh bjones` disables both accounts, removes the groups and opens a ticket.

## Troubleshooting practice
`bash chaos.sh` breaks something at random. Investigate, fix it, run `bash chaos.sh check`, then write it up in `kb/` using `kb/TEMPLATE.md`. `bash chaos-test.sh` tests every fault and fix (spoilers).

## Roadmap
1. Domain controller (Samba Active Directory, DNS, Kerberos)
2. Help desk (GLPI) and monitoring (Uptime Kuma)
3. Automated onboarding and offboarding
4. Chaos script, knowledge base articles and demo video
