<?php
// Reader pages prepared in the admin's browser (hosts without poppler): staging, commit, serving without a PDF.

require_once __DIR__ . '/../config/env.php';
loadEnv(__DIR__ . '/../.env');

spl_autoload_register(function (string $class) {
    if (str_starts_with($class, 'App\\')) {
        $path = __DIR__ . '/../src/' . str_replace('\\', '/', substr($class, 4)) . '.php';
        if (file_exists($path)) {
            require $path;
        }
    }
});

use App\Database\Db;
use App\Http\ApiException;
use App\Reader\PdfPageRenderer;

$STORAGE = __DIR__ . '/../storage/books';
$db = Db::connection();
$failures = 0;

function check(string $name, bool $ok): void
{
    global $failures;
    echo ($ok ? 'PASS: ' : 'FAIL: ') . "$name\n";
    $failures += $ok ? 0 : 1;
}

function rejected(callable $fn, int $status, string $code): bool
{
    try {
        $fn();
        return false;
    } catch (ApiException $e) {
        return $e->statusCode === $status && $e->errorCode === $code;
    }
}

$db->prepare('INSERT INTO books (title, online_price, hardcopy_price, published) VALUES (?, 100, 200, 0)')
    ->execute(['RPG throwaway ' . getmypid()]);
$id = (int) $db->lastInsertId();
$pageCount = fn () => $db->query("SELECT page_count FROM books WHERE id = $id")->fetchColumn();

try {
    // Two pages staged, no PDF anywhere.
    file_put_contents(PdfPageRenderer::stagingPath($id, 1), 'page-one');
    file_put_contents(PdfPageRenderer::stagingPath($id, 2), 'page-two');
    check('staging folder is outside the live pages', is_file("$STORAGE/$id/pages-upload/2.jpg") && !is_dir("$STORAGE/$id/pages"));
    check('commit with a missing page is refused (409 pages_incomplete)', rejected(fn () => PdfPageRenderer::commitPages($id, 3), 409, 'pages_incomplete'));
    check('refused commit leaves page_count empty', $pageCount() === null);
    check('page count 0 is refused', rejected(fn () => PdfPageRenderer::commitPages($id, 0), 400, 'validation_error'));
    check('page number 0 is refused', rejected(fn () => PdfPageRenderer::stagingPath($id, 0), 400, 'validation_error'));

    PdfPageRenderer::commitPages($id, 2);
    check('commit records page_count', (int) $pageCount() === 2);
    check('commit moves the pages live and removes the staging folder', is_file("$STORAGE/$id/pages/1.jpg") && !is_dir("$STORAGE/$id/pages-upload"));
    check('pageCount() works without a PDF', PdfPageRenderer::pageCount($id) === 2);
    check('pagePath() serves an uploaded page without a PDF', file_get_contents(PdfPageRenderer::pagePath($id, 2)) === 'page-two');
    check('page beyond the count is 404', rejected(fn () => PdfPageRenderer::pagePath($id, 3), 404, 'not_found'));

    // A new upload (page 1 restarts staging) replaces the old set only on commit.
    file_put_contents(PdfPageRenderer::stagingPath($id, 2), 'stale'); // leftover from an abandoned upload
    file_put_contents(PdfPageRenderer::stagingPath($id, 1), 'new-one');
    check('page 1 starts a fresh upload (old staged pages dropped)', !is_file("$STORAGE/$id/pages-upload/2.jpg"));
    check('old pages still served while a new upload is in progress', file_get_contents(PdfPageRenderer::pagePath($id, 1)) === 'page-one');
    PdfPageRenderer::commitPages($id, 1);
    check('re-commit swaps in the new set', file_get_contents(PdfPageRenderer::pagePath($id, 1)) === 'new-one' && (int) $pageCount() === 1);
    check('re-commit removes the previous set', !is_file("$STORAGE/$id/pages/2.jpg") && glob("$STORAGE/$id/pages-old-*") === []);
} finally {
    foreach (glob("$STORAGE/$id/*/*") ?: [] as $f) {
        @unlink($f);
    }
    foreach (glob("$STORAGE/$id/*") ?: [] as $f) {
        is_dir($f) ? @rmdir($f) : @unlink($f);
    }
    @rmdir("$STORAGE/$id");
    $db->prepare('DELETE FROM books WHERE id = ?')->execute([$id]);
}

echo $failures ? "\n$failures check(s) FAILED\n" : "\nAll reader page checks passed\n";
exit($failures ? 1 : 0);
