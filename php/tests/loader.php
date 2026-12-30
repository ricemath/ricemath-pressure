<?php

declare(strict_types=1);

use RiceMath\Pressure\ErrorKind;
use RiceMath\Pressure\Library;
use RiceMath\Pressure\PressureException;

require __DIR__ . '/Check.php';

Check::load();
$good = getenv('RICEMATH_PRESSURE_LIB');
$n = 0;

// The order of the places to try.
putenv('RICEMATH_PRESSURE_LIB=/no/such/folder/' . Library::fileName());
$list = Library::candidates();
Check::that($list[0] === '/no/such/folder/' . Library::fileName(), 'the variable is the first place');
Check::that(str_contains($list[1], DIRECTORY_SEPARATOR . 'lib' . DIRECTORY_SEPARATOR), 'php/lib/ is second');
Check::that($list[2] === Library::fileName(), 'the search of the system is last');
$n += 3;

// A library that is not found: the exception names each place that was tried.
try {
    Library::load();
    if (is_file($list[1]) || @dlopenWorks($list[2])) {
        echo "loader: a library is in php/lib/ or on the system; the failure case is skipped\n";
    } else {
        Check::fail('no exception for a missing library');
    }
} catch (PressureException $e) {
    Check::that($e->kind === ErrorKind::Internal, 'the kind of a missing library is Internal');
    Check::that(str_contains($e->reason, '/no/such/folder/'), 'the exception names the variable path');
    Check::that(str_contains($e->reason, $list[2]), 'the exception names the system search');
    $n += 3;
}

// The variable finds the library.
if (is_string($good) && $good !== '') {
    putenv('RICEMATH_PRESSURE_LIB=' . $good);
    $ffi = Library::load();
    $size = $ffi->new('size_t[1]');
    $status = $ffi->rm_pressure_settings_size($size);
    Check::that($status === 0 && $size[0] > 0, 'the library loaded with the variable answers');
    $n++;
}
Check::finish('loader', $n, 3);

function dlopenWorks(string $name): bool
{
    try {
        \FFI::cdef('int rm_pressure_nothing(void);', $name);
        return true;
    } catch (\FFI\Exception) {
        return false;
    }
}
