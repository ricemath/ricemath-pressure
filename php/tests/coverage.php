<?php

declare(strict_types=1);

// Each function of the C headers needs a call in the wrapper or a line in not-in-this-package.tsv.
require __DIR__ . '/Check.php';

Check::load();
$root = Check::root();
$header = (string) file_get_contents($root . '/capi/include/ricemath_pressure.h');
preg_match_all('/^\w+ rm_pressure_(\w+)\(/m', $header, $m);
$names = $m[1];
Check::that(count($names) > 0, 'no function found in the C headers');
$wrapper = (string) file_get_contents($root . '/php/src/Pressure.php');
$reasons = [];
foreach (Check::lines('php/not-in-this-package.tsv') as $line) {
    if ($line === '') {
        continue;
    }
    $cells = explode("\t", $line);
    Check::that(count($cells) === 2 && trim($cells[1]) !== '', "bad line in the tsv: $line");
    $reasons[$cells[0]] = $cells[1] ?? '';
}
$checked = 0;
foreach ($names as $name) {
    $called = str_contains($wrapper, "'$name'");
    $listed = isset($reasons[$name]);
    Check::that($called || $listed, "function $name has no PHP call and no line in not-in-this-package.tsv");
    Check::that(!($called && $listed), "function $name has a call and a line in the tsv");
    $checked++;
}
foreach (array_keys($reasons) as $name) {
    Check::that(in_array($name, $names, true), "the tsv names $name, which is not in the headers");
}
Check::finish('coverage', $checked, 1);
