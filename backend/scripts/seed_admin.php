<?php

require_once __DIR__ . '/../config/env.php';
loadEnv(__DIR__ . '/../.env');

spl_autoload_register(function (string $class) {
    $prefix = 'App\\';
    if (!str_starts_with($class, $prefix)) {
        return;
    }
    $relative = substr($class, strlen($prefix));
    $path = __DIR__ . '/../src/' . str_replace('\\', '/', $relative) . '.php';
    if (file_exists($path)) {
        require $path;
    }
});

use App\Auth\Password;
use App\Database\Db;

// Without SSH (shared hosting) run it once from hPanel > Cron Jobs and delete the job afterwards.
// --reset changes the password of an existing admin (rotation).
[, $username, $password, $flag] = $argv + [null, null, null, null];
$reset = $flag === '--reset';

if (!$username || !$password || ($flag !== null && !$reset)) {
    fwrite(STDERR, "Usage: php scripts/seed_admin.php <username> <password> [--reset]\n");
    exit(1);
}
if (strlen($password) < 12) {
    fwrite(STDERR, "Password must be at least 12 characters.\n");
    exit(1);
}

$db = Db::connection();
$stmt = $db->prepare('SELECT id FROM admins WHERE username = :username');
$stmt->execute(['username' => $username]);
if ($stmt->fetch()) {
    if (!$reset) {
        fwrite(STDERR, "Admin '{$username}' already exists (add --reset to change its password).\n");
        exit(1);
    }
    $db->prepare('UPDATE admins SET password_hash = :password_hash WHERE username = :username')
        ->execute(['username' => $username, 'password_hash' => Password::hash($password)]);
    echo "Admin '{$username}' password changed.\n";
    exit(0);
}

$stmt = $db->prepare('INSERT INTO admins (username, password_hash) VALUES (:username, :password_hash)');
$stmt->execute(['username' => $username, 'password_hash' => Password::hash($password)]);

echo "Admin '{$username}' created.\n";
