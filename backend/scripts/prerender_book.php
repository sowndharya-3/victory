<?php

// Pre-renders every reader page of a book into the server-side page cache (storage/books/{id}/pages/), so the
// first customer to open a page gets it from cache (milliseconds) instead of waiting for pdftoppm (about 2-6 s
// per page). Uses the same renderer, limits and cache as the reader API; already cached pages are skipped.
//
// Run after uploading or replacing a book PDF (a new upload clears that book's cache):
//   php scripts/prerender_book.php <bookId>      one book
//   php scripts/prerender_book.php all           every book that has a PDF
// Exit: 0 all pages cached, 2 some pages failed (listed; the reader will retry them on demand), 1 fatal.
// Safe to re-run and safe while the site is live (per-page locks are shared with the reader).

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

use App\Database\Db;
use App\Reader\PdfPageRenderer;

if (PHP_SAPI !== 'cli') {
    exit(1);
}

$arg = $argv[1] ?? '';
if ($arg === 'all') {
    $ids = [];
    foreach (Db::connection()->query('SELECT id FROM books ORDER BY id')->fetchAll(PDO::FETCH_COLUMN) as $id) {
        if (is_file(__DIR__ . "/../storage/books/$id/book.pdf")) {
            $ids[] = (int) $id;
        }
    }
} elseif (ctype_digit($arg) && (int) $arg > 0) {
    $ids = [(int) $arg];
} else {
    fwrite(STDERR, "Usage: php scripts/prerender_book.php <bookId>|all\n");
    exit(1);
}

$failed = 0;
foreach ($ids as $bookId) {
    try {
        $pages = PdfPageRenderer::pageCount($bookId);
    } catch (Throwable $e) {
        fwrite(STDERR, "book $bookId: cannot read page count (" . $e->getMessage() . ")\n");
        $failed++;
        continue;
    }
    $start = microtime(true);
    $bad = [];
    for ($p = 1; $p <= $pages; $p++) {
        try {
            PdfPageRenderer::pagePath($bookId, $p);
        } catch (Throwable $e) {
            $bad[] = $p;
        }
        if ($p % 20 === 0 || $p === $pages) {
            printf("book %d: %d/%d pages (%.0f s)\n", $bookId, $p, $pages, microtime(true) - $start);
        }
    }
    if ($bad) {
        $failed += count($bad);
        echo "book $bookId: failed pages " . implode(', ', $bad) . "\n";
    }
}
exit($failed > 0 ? 2 : 0);
