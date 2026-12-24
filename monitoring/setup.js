// Creates the Uptime Kuma admin account and monitors, then waits until all are up.
// Runs inside the kuma container, which already ships socket.io-client.
const { createRequire } = require("module");
const { io } = createRequire("/app/package.json")("socket.io-client");

const username = "admin";
const password = process.env.ADMIN_PASSWORD;
const wanted = [
    { name: "Help desk (web)", type: "http", url: "http://glpi/" },
    { name: "Domain controller (LDAP)", type: "port", hostname: "dc", port: 389 },
    { name: "Domain controller (Kerberos)", type: "port", hostname: "dc", port: 88 },
];

const socket = io("http://localhost:3001", { transports: ["websocket"] });
const latest = {};          // monitor id -> most recent status (1 = up)
let monitors = {};

socket.on("monitorList", (list) => (monitors = list));
// Monitors added after login arrive one at a time under a different event
socket.on("updateMonitorIntoList", (list) => Object.assign(monitors, list));
socket.on("heartbeat", (beat) => (latest[beat.monitorID] = beat.status));
socket.on("heartbeatList", (id, beats) => {
    if (beats.length) latest[id] = beats[beats.length - 1].status;
});

const call = (event, ...args) =>
    new Promise((resolve, reject) =>
        socket.timeout(5000).emit(event, ...args, (err, reply) => (err ? reject(new Error(`${event} timed out`)) : resolve(reply)))
    );
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const check = (event, reply) => {
    if (!reply.ok) throw new Error(`${event}: ${reply.msg}`);
};

async function main() {
    await new Promise((resolve, reject) => {
        socket.once("connect", resolve);
        socket.once("connect_error", reject);
    });
    // Kuma starts listening a moment after the connection opens and drops anything sent
    // before that, so keep asking until it answers.
    let needSetup;
    for (let attempt = 1; needSetup === undefined; attempt++) {
        try {
            needSetup = await call("needSetup");
        } catch (e) {
            if (attempt === 6) throw e;
        }
    }
    if (needSetup) check("setup", await call("setup", username, password));
    check("login", await call("login", { username, password, token: "" }));
    await sleep(2000);      // let the existing monitor list arrive

    const have = new Set(Object.values(monitors).map((m) => m.name));
    for (const monitor of wanted.filter((m) => !have.has(m.name))) {
        check(monitor.name, await call("add", {
            interval: 20, retryInterval: 20, maxretries: 0, timeout: 16,
            accepted_statuscodes: ["200-299"], conditions: [], notificationIDList: {},
            kafkaProducerBrokers: [], kafkaProducerSaslOptions: {}, rabbitmqNodes: [],
            ...monitor,
        }));
    }

    for (let i = 0; i < 40; i++) {
        await sleep(3000);
        const ours = Object.values(monitors).filter((m) => wanted.some((w) => w.name === m.name));
        if (ours.length === wanted.length && ours.every((m) => latest[m.id] === 1)) {
            ours.forEach((m) => console.log(`   UP  ${m.name}`));
            return;
        }
    }
    Object.values(monitors).forEach((m) => console.log(`   status ${latest[m.id]}  ${m.name}`));
    throw new Error("Not every monitor came up");
}

main().then(
    () => process.exit(0),
    (e) => { console.error(e.message); process.exit(1); }
);
