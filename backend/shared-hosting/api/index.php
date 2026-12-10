<?php
// Shared hosting (no symbolic links): copy this folder to public_html/api, next to the backend folder
// vtee-backend/ that sits OUTSIDE public_html. Covers, index files and previews are saved under this
// folder's uploads/, so the website serves them; private book files stay in vtee-backend/storage.
define('VTEE_PUBLIC_DIR', __DIR__);
require __DIR__ . '/../../vtee-backend/public/index.php';
