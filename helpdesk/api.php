<?php
// Help desk side of onboarding and offboarding, using GLPI's REST API.
// Runs inside the glpi container: the API accepts calls from localhost.
const API = 'http://127.0.0.1/apirest.php';
const SELF_SERVICE = 1;     // GLPI's built-in profile for ordinary employees

function call(string $method, string $path, array $headers, ?array $input = null): array
{
    $ch = curl_init(API . $path);
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST  => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER     => array_merge(['Content-Type: application/json'], $headers),
    ]);
    if ($input !== null) {
        curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode(['input' => $input]));
    }
    $body = curl_exec($ch);
    $status = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    if ($body === false || $status >= 300) {
        fwrite(STDERR, "Help desk API $method $path failed (HTTP $status): $body\n");
        exit(1);
    }
    return json_decode($body, true) ?? [];
}

function findUser(string $name, array $auth): ?array
{
    $query = http_build_query(['searchText' => ['name' => "^$name\$"]]);
    foreach (call('GET', "/User?$query", $auth) as $user) {
        if (strcasecmp($user['name'], $name) === 0) {
            return $user;
        }
    }
    return null;
}

function ticket(string $title, string $text, int $userId, array $auth): void
{
    $ticket = call('POST', '/Ticket', $auth, [
        'name' => $title,
        'content' => $text,
        'type' => 2,                    // 2 = request
        '_users_id_requester' => $userId,
    ]);
    echo "   Ticket #{$ticket['id']}: $title\n";
}

[, $action, $username] = $argv;
$login = base64_encode('glpi:' . getenv('ADMIN_PASSWORD'));
$session = call('GET', '/initSession', ["Authorization: Basic $login"]);
$auth = ["Session-Token: {$session['session_token']}"];
$user = findUser($username, $auth);

if ($action === 'onboard') {
    [, , , $first, $last, $department] = $argv;
    $password = getenv('NEW_PASSWORD');
    $fields = [
        'name' => $username, 'firstname' => $first, 'realname' => $last,
        'password' => $password, 'password2' => $password, 'is_active' => 1,
    ];
    if ($user === null) {
        $id = call('POST', '/User', $auth, $fields + ['_profiles_id' => SELF_SERVICE, '_entities_id' => 0])['id'];
    } else {                            // returning employee: reactivate
        $id = $user['id'];
        call('PUT', "/User/$id", $auth, ['id' => $id] + $fields);
    }
    ticket("Onboarding: $first $last", "Department: $department. Accounts created. To do: issue laptop, confirm first login.", $id, $auth);
} elseif ($action === 'offboard') {
    if ($user === null) {
        fwrite(STDERR, "No help desk account for $username\n");
        exit(1);
    }
    call('PUT', "/User/{$user['id']}", $auth, ['id' => $user['id'], 'is_active' => 0]);
    ticket("Offboarding: $username", 'Accounts disabled and groups removed. To do: collect laptop.', $user['id'], $auth);
} elseif ($action === 'status') {
    echo $user === null ? "missing\n" : ($user['is_active'] ? "active\n" : "disabled\n");
}
call('GET', '/killSession', $auth);
