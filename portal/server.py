"""A one-page home screen for the lab: what is running, and links to the web apps."""
import socket
from concurrent.futures import ThreadPoolExecutor
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# name, what it does, container, port it listens on, web port to link to (or None)
SERVICES = [
    ("Help desk", "Where staff problems are tracked as tickets (GLPI)", "glpi", 80, 8080),
    ("Monitoring", "Watches the services and flags outages (Uptime Kuma)", "kuma", 3001, 3001),
    ("Logins", "Checks usernames and passwords (Kerberos)", "dc", 88, None),
    ("Staff directory", "The list of users and groups (LDAP)", "dc", 389, None),
    ("Database", "Stores the help desk's records (MariaDB)", "db", 3306, None),
]


def is_up(service):
    try:
        with socket.create_connection((service[2], service[3]), timeout=2):
            return True
    except OSError:
        return False


def page():
    with ThreadPoolExecutor() as pool:
        states = list(pool.map(is_up, SERVICES))
    cards = ""
    for (name, about, _, _, web), up in zip(SERVICES, states):
        link = f'<a data-port="{web}" target="_blank" href="http://localhost:{web}">Open (port {web})</a>' if web else ""
        cards += (f'<section class="{"up" if up else "down"}"><h2>{name}</h2>'
                  f'<strong>{"Running" if up else "Down"}</strong><p>{about}</p>{link}</section>')
    return f"""<!doctype html>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="10">
<title>IT Lab</title>
<style>
 body {{ font: 16px system-ui, sans-serif; background: #111827; color: #e5e7eb; max-width: 820px; margin: 40px auto; padding: 0 16px }}
 main {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(230px, 1fr)); gap: 16px }}
 section {{ background: #1f2937; border-radius: 10px; padding: 16px; border-top: 5px solid }}
 .up {{ border-color: #22c55e }} .up strong {{ color: #22c55e }}
 .down {{ border-color: #ef4444 }} .down strong {{ color: #ef4444 }}
 h2 {{ margin: 0 0 4px; font-size: 18px }} a {{ color: #93c5fd }}
</style>
<h1>IT Lab: a small company network</h1>
<p>{sum(states)} of {len(states)} services running. This page refreshes every 10 seconds.</p>
<main>{cards}</main>
<script>
 // In a Codespace each port has its own address, such as name-8000.app.github.dev
 if (location.hostname.includes("-8000."))
   for (const a of document.querySelectorAll("a[data-port]"))
     a.href = "https://" + location.hostname.replace("-8000.", "-" + a.dataset.port + ".");
</script>"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = page().encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
