# Two-minute demo

## Before recording
- Run `bash test.sh` and wait for ALL CHECKS PASSED.
- Open monitoring (port 3001) and the help desk (port 8080) and sign in.
- Do one practice run. Use a new username for each take, then offboard that name.

## Script
| Time | Show | Say |
|---|---|---|
| 0:00 | README | "This is a small company network that runs on demand: logins, a help desk and monitoring." |
| 0:15 | Monitoring | "These checks watch the help desk and the domain controller." |
| 0:30 | `bash onboard.sh bjones Ben Jones IT` | "One command creates the domain account, group, help desk account and ticket." |
| 0:50 | Help desk: the user and the ticket | "The new hire shows up here, with a ticket for the remaining tasks." |
| 1:05 | `bash chaos.sh break 4` | "Now a user reports they can't log in." |
| 1:15 | `docker compose exec dc smbclient //localhost/netlogon -U 'jdoe%New-Hire-Passw0rd!' -c ls` | "The error says the account is disabled." |
| 1:30 | `docker compose exec dc samba-tool user enable jdoe` then `bash chaos.sh check` | "I re-enable it and confirm the fix." |
| 1:45 | `bash offboard.sh bjones` | "Offboarding disables access but keeps the history." |
