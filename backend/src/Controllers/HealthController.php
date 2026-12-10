<?php

namespace App\Controllers;

use App\Database\Db;

class HealthController
{
    /** Release of this backend; the deployment package and the frontend build carry the same number. */
    public const VERSION = '1.1.0';

    public function check(): void
    {
        try {
            Db::connection()->query('SELECT 1');
        } catch (\Throwable $e) {
            error_log('health: database unreachable (' . get_class($e) . ')'); // no host, user or message
            http_response_code(503);
            echo json_encode(['status' => 'error', 'database' => 'unreachable', 'version' => self::VERSION]);
            return;
        }
        echo json_encode(['status' => 'ok', 'database' => 'ok', 'version' => self::VERSION]);
    }
}
