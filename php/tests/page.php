<?php

declare(strict_types=1);

// Run the example of php/README.md and compare its output with the output on the page.
require __DIR__ . '/Check.php';

$root = Check::root();
$page = (string) file_get_contents($root . '/php/README.md');
$n = 0;
Check::that(!str_contains($page, '<!-- package: in preparation -->'), 'the page is still in preparation');
$n++;
$ok = preg_match('/```php\n(.*?)```.*?\nOutput:\n+```text\n(.*?)```/s', $page, $m) === 1;
Check::that($ok, 'the page has no php example followed by "Output:" and a text block');
if ($ok) {
    $dir = $root . '/target/php';
    if (!is_dir($dir)) {
        mkdir($dir, 0777, true);
    }
    $file = $dir . '/example.php';
    file_put_contents($file, $m[1]);
    $cmd = escapeshellarg(PHP_BINARY) . ' -d ffi.enable=1 -d error_reporting=-1 '
        . '-d display_errors=1 ' . escapeshellarg($file) . ' 2>&1';
    $cwd = getcwd();
    chdir($root);
    $got = (string) shell_exec($cmd);
    chdir($cwd === false ? $root : $cwd);
    Check::that($got === $m[2], "the example output differs.\n--- got:\n$got--- page:\n{$m[2]}");
    $n++;
}
foreach (['## Release notes', '## Functions', '<!-- functions:start -->'] as $part) {
    Check::that(str_contains($page, $part), "the page lacks $part");
    $n++;
}
Check::finish('page', $n, 4);
