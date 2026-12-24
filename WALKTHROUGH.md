# What this project is, in plain English

It is a pretend small company's IT department that can be switched on when needed.
Run `bash demo.sh` for a guided tour.

| Part | Think of it as | Real job |
|---|---|---|
| Domain controller (Samba) | The front desk that checks ID badges | Stores users and groups, checks passwords |
| Help desk (GLPI) | The to-do list for IT | Tracks requests and problems as tickets |
| Monitoring (Uptime Kuma) | A smoke alarm | Shows when a service stops responding |
| Database (MariaDB) | The filing cabinet | Keeps the help desk's records |
| Onboard / offboard scripts | A new hire and leaver checklist that runs itself | Creates and removes access consistently |
| Chaos script | A fire drill | Causes a fault to practise troubleshooting |
| Home page | The building directory | Shows what is running and links to it |
