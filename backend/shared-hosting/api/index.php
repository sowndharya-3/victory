<?php
// Shared hosting (no symbolic links): copy this folder to public_html/api. The backend folder vtee-backend/
// must sit NEXT TO public_html (outside the website), e.g. domains/<site>/vtee-backend. Covers, index files
// and previews are saved under this folder's uploads/, so the website serves them; private book files stay
// in vtee-backend/storage.
$backend = __DIR__ . '/../../vtee-backend/public/index.php';
if (!is_file($backend)) {
    error_log('vtee api: backend folder not found next to public_html');
    http_response_code(503);
    header('Content-Type: application/json');
    echo json_encode(['status' => 'error', 'error' => ['code' => 'backend_missing', 'message' => 'Server setup incomplete: the backend folder is not next to public_html']]);
    exit;
}
define('VTEE_PUBLIC_DIR', __DIR__);
require $backend;
